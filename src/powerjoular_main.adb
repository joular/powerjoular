--
--  Copyright (c) 2020-2026, Adel Noureddine.
--  All rights reserved. This program and the accompanying materials
--  are made available under the terms of the
--  GNU General Public License v3.0 only (GPL-3.0-only)
--  which accompanies this distribution, and is available at:
--  https://www.gnu.org/licenses/gpl-3.0.en.html
--
--  Author : Adel Noureddine
--

with Ada.Command_Line; use Ada.Command_Line;
with Ada.Exceptions;
with Ada.Real_Time; use Ada.Real_Time;
with Ada.Text_IO; use Ada.Text_IO;

with PowerJoular; use PowerJoular;
with PowerJoular.CSV;
with PowerJoular.Help;
with PowerJoular.Monitor;
with PowerJoular.Options; use PowerJoular.Options;
with PowerJoular.Platform;
with PowerJoular.Ring_Buffer;
with PowerJoular.Stop;
with PowerJoular.Terminal;

-- Read the command line, then measure once a cycle until Ctrl+C, and send each cycle to the outputs asked for
procedure PowerJoular_Main is

    Config : Settings;
    Result : Outcome;

    Interval : constant Time_Span := To_Time_Span (Cycle_Interval);

    -- End of the cycle being measured
    Deadline : Time;

    Data : Cycle;

    -- Only the first failed cycle is reported, not one every second
    Reported_Failure : Boolean := False;

    --------------------------------------------------

    -- Wait until Ending, waking up regularly to notice a stop quickly
    -- Ending more than a cycle away means the clock was set back (on macOS it follows the wall clock), so stop waiting
    procedure Wait_Until (Ending : in Time) is
        Step : constant Duration := 0.1;
    begin
        while not Stop.Asked loop
            exit when Clock >= Ending or else Ending - Clock > Interval;
            delay Duration'Min (Step, To_Duration (Ending - Clock));
        end loop;
    end Wait_Until;

    --------------------------------------------------

    -- The files first, so a fault on the terminal never costs them a row
    procedure Publish (Data : in Cycle) is
    begin
        if Config.Write_CSV then
            CSV.Write (Data);
        end if;

        if Config.Write_Ring_Buffer then
            Ring_Buffer.Write (Data);
        end if;

        if Config.Show_Terminal then
            Terminal.Show (Data, Config, Monitor.CPU_Available, Monitor.GPU_Available);
        end if;
    end Publish;

    --------------------------------------------------

    procedure Shut_Down is
    begin
        Ring_Buffer.Close;
        Monitor.Stop;
        Terminal.Stop;
    end Shut_Down;

    --------------------------------------------------

    -- In its own window (Start menu, Explorer), which closes as PowerJoular ends: leave the message on screen
    procedure Wait_Before_Closing is
    begin
        if Config.Own_Window then
            Put_Line (Standard_Error, "Press Enter to close.");
            Skip_Line;
        end if;
    exception
        when others =>
            null;
    end Wait_Before_Closing;

    --------------------------------------------------

begin
    Terminal.Enable_Escape_Sequences;

    Parse (Config, Result);

    case Result is
        when Finished =>
            return;

        when Rejected =>
            Set_Exit_Status (Failure);
            return;

        when Run =>
            null;
    end case;

    Stop.Install;

    -- Before starting the sources, which can take a second (powermetrics)
    Terminal.Start (Config);

    Monitor.Start (Config);
    Deadline := Clock + Interval;

    if Config.Write_Ring_Buffer and then not Ring_Buffer.Open then
        Config.Write_Ring_Buffer := False;

        -- With nothing else to write to, going on would measure for no one
        if not Config.Show_Terminal and then not Config.Write_CSV then
            Put_Line (Standard_Error, "powerjoular: cannot open the ring buffer at " & Ring_Buffer.Path & ".");
            Shut_Down;
            Set_Exit_Status (Failure);
            return;
        end if;

        Put_Line (Standard_Error,
                  "powerjoular: cannot open the ring buffer at " & Ring_Buffer.Path
                  & ", the monitoring goes on without it.");
    end if;

    if Config.Write_CSV then
        CSV.Start (Config);
    end if;

    if Config.Show_Debug then
        Help.Show_System_Info (Config, Monitor.CPU_Available, Monitor.GPU_Available);
    end if;

    -- Ctrl+C while the sources were starting (it reaches powermetrics too): nothing to report
    if Stop.Asked then
        Shut_Down;
        return;
    end if;

    if not Config.Read_VM and then not Monitor.CPU_Available and then not Monitor.GPU_Available then
        Put_Line (Standard_Error, "powerjoular: no power source found on this machine.");
        Put_Line (Standard_Error, Platform.No_Power_Source_Hint);
        Shut_Down;
        Wait_Before_Closing;
        Set_Exit_Status (Failure);
        return;
    end if;

    while not Stop.Asked loop
        Wait_Until (Deadline);
        exit when Stop.Asked;

        -- A failed cycle (a source that stops answering, a process that ends mid-reading) doesn't stop the monitoring
        begin
            Monitor.Measure (Data);
            Publish (Data);
        exception
            when E : others =>
                -- Writing to a closed pipe fails once the stop is asked: that is no failure to report
                if not Reported_Failure and then not Stop.Asked then
                    Reported_Failure := True;
                    Terminal.Report ("a cycle failed, the monitoring goes on.",
                                     Ada.Exceptions.Exception_Information (E));
                end if;
        end;

        -- After a sleep, or when far behind, start again from now instead of catching up
        -- Far ahead: the clock was set back
        Deadline := Deadline + Interval;

        if Deadline < Clock or else Deadline > Clock + Interval then
            Deadline := Clock + Interval;
        end if;
    end loop;

    Shut_Down;
exception
    when E : others =>
        Shut_Down;
        Put_Line (Standard_Error, "powerjoular: stopped on an unexpected error.");
        Put_Line (Standard_Error, Ada.Exceptions.Exception_Information (E));
        Wait_Before_Closing;
        Set_Exit_Status (Failure);
end PowerJoular_Main;
