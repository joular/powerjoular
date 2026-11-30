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

with Ada.Characters.Latin_1; use Ada.Characters.Latin_1;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;

with CPU_Load;
with Joular_Core;

with PowerJoular.Ring_Buffer;
with PowerJoular.Terminal;

package body PowerJoular.Help is

    -- Section title in yellow, or plain when the output is not a terminal
    function Title (Text : in String) return String is (Terminal.Colour (Text, "93"));

    Rule : constant String := "--------------------------";

    --------------------------------------------------

    procedure Show_Help is
    begin
        Put_Line (Terminal.Banner);
        Put_Line (Rule);
        Put_Line ("PowerJoular is a multi-platform power monitoring tool.");
        Put_Line ("It estimates the power consumption every second of:");
        Put_Line (HT & "- Intel (since Sandy Bridge) and AMD (Ryzen, EPYC) processors, through RAPL");
        Put_Line (HT & "- Nvidia Jetson modules (JetPack 5 and later), through their power monitors");
        Put_Line (HT & "- Raspberry Pi and Asus Tinker Board processors, through power models");
        Put_Line (HT & "- Macs, through powermetrics: the processor and the graphic card of the chip on Apple Silicon, the processor on Intel");
        Put_Line (HT & "- Nvidia and AMD graphic cards, when the card reports its power");
        Put_Line (HT & "- One process, or one application and every process of it");
        Put_Line (Rule);
        Put_Line (Title ("Usage:"));
        Put_Line (HT & "powerjoular.exe (on Windows)");
        Put_Line (HT & "powerjoular (on Raspberry Pi, and on Nvidia Jetson with JetPack 6 and later)");
        Put_Line (HT & "sudo powerjoular (on macOS, as powermetrics needs elevated access)");
        Put_Line (HT & "sudo powerjoular (on Linux, as RAPL needs elevated access. Otherwise give read rights to RAPL energy files)");
        Put_Line (HT & "sudo powerjoular (on Nvidia Jetson with JetPack 5, as its power monitors need elevated access)");
        Put_Line (HT & "sudo powerjoular (on FreeBSD, as RAPL needs elevated access and the cpuctl module: kldload cpuctl)");
        Put_Line (Rule);
        Put_Line (Title ("Options:"));
        Put_Line (HT & "-h: show this help message");
        Put_Line (HT & "-v: show the version number");
        Put_Line (HT & "-t: print the power data on the terminal");
        Put_Line (HT & "-i: show the visual TUI with power data on the whole terminal along with bars and a chart");
        Put_Line (HT & "-d: print the available hardware components on start up");
        Put_Line (HT & "-p pid: monitor the process with this PID number");
        Put_Line (HT & "-a appName: monitor this application, and every process of it");
        Put_Line (HT & "-f filename: export the power data to this file, in CSV format");
        Put_Line (HT & "-o filename: keep only the latest power data in this file (the file is overwritten every second)");
        Put_Line (HT & "-r: write the power data to a shared memory ring buffer, useful for another program to read with low latency");
        Put_Line (HT & "-m filename: read the power of this machine from the file the host writes, when running inside a virtual machine");
        Put_Line (HT & "-s format: format of that VM file, either 'powerjoular' (the 3 column CSV that -o writes for a monitored process, the power being the third column) or 'watts' (one column with the power only)");
        Put_Line (HT & HT & "with 'powerjoular', point -m at the file of the process the virtual machine runs as on the host, the one carrying the process number, and not at the file of the whole host machine");
        Put_Line ("You can mix the options, except -f with -o and -p with -a, i.e., powerjoular -tp 144 monitors the process 144 and prints it on the terminal.");
        Put_Line (Rule);
        Put_Line (Title ("Ring buffer:"));
        Put_Line ("With -r, the power data of every second is written to a small shared memory area, which any program on the same machine can read with low latency.");
        Put_Line ("It holds a counter of 8 bytes followed by 5 entries of 56 bytes: the time of the measurement, then the CPU, GPU and total power, the CPU usage, and the power and CPU usage of the monitored process or application.");
        Put_Line ("Those last two are -1 when the process or the application could not be read at all: it has stopped, or this user is not allowed to access the information needed. The terminal shows the same as 'n/a', and the CSV file of the monitored process gives -1.0000 in both of its value columns.");
        Put_Line (Rule);
        Put_Line (Title ("Service (Linux only):"));
        Put_Line ("A systemd service is installed along with the program. It runs PowerJoular with the -o option, and writes the power data to /run/powerjoular/powerjoular-service.csv.");
        Put_Line ("Start it with: systemctl start powerjoular.service, and have it run on boot with: systemctl enable powerjoular.service");
        Put_Line (Rule);
        Put_Line (Title ("About:"));
        Put_Line ("PowerJoular is written and maintained by Prof. Adel Noureddine.");
        Put_Line ("It measures the hardware using the Joular Core library, and the CPU load using the CPU Load library.");
        Put_Line (Rule);
        Put_Line (Title ("Copyright:"));
        Put_Line ("Copyright (c) 2020-2026, Adel Noureddine. PowerJoular is licensed under the GNU GPL 3 license only (GPL-3.0-only).");
    end Show_Help;

    --------------------------------------------------

    procedure Show_Version is
    begin
        Put_Line (Version);
    end Show_Version;

    --------------------------------------------------

    procedure Show_System_Info (Config : in Options.Settings;
                                CPU_Available : in Boolean;
                                GPU_Available : in Boolean) is

        function Availability (Available : in Boolean) return String is
            (if Available then "available" else "not available");
    begin
        -- On a terminal the banner already gave it
        if not Terminal.Escapes_Enabled then
            Put_Line ("PowerJoular " & Version);
        end if;

        Put_Line (HT & "Joular Core library: " & Joular_Core.Version);
        Put_Line (HT & "CPU Load library: " & CPU_Load.Version);

        -- Inside a virtual machine, the CPU is not measured and the host writes its power to a file
        if Config.Read_VM then
            Put_Line (HT & "CPU power: read from " & To_String (Config.VM_File));
        else
            Put_Line (HT & "CPU power: " & Availability (CPU_Available));
        end if;

        Put_Line (HT & "GPU power: " & Availability (GPU_Available));

        if Config.Write_Ring_Buffer then
            Put_Line (HT & "Ring buffer: " & Ring_Buffer.Path);
        end if;
    end Show_System_Info;

end PowerJoular.Help;
