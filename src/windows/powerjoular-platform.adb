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

with Ada.Environment_Variables;
with Ada.Strings.UTF_Encoding.Wide_Strings;
with Interfaces.C; use Interfaces.C;
with System.Storage_Elements; use System.Storage_Elements;

package body PowerJoular.Platform is

    use type System.Address;

    -- Handles are pointers, and INVALID_HANDLE_VALUE is (HANDLE) -1
    subtype HANDLE is System.Address;
    INVALID_HANDLE_VALUE : constant HANDLE := To_Address (Integer_Address'Last);

    STD_OUTPUT_HANDLE : constant unsigned := 16#FFFF_FFF5#; -- (DWORD) -11
    ENABLE_VIRTUAL_TERMINAL_PROCESSING : constant unsigned := 16#0004#;

    FILE_ATTRIBUTE_REPARSE_POINT : constant unsigned := 16#0000_0400#;
    INVALID_FILE_ATTRIBUTES : constant unsigned := 16#FFFF_FFFF#;

    GENERIC_READ : constant unsigned := 16#8000_0000#;
    GENERIC_WRITE : constant unsigned := 16#4000_0000#;
    FILE_SHARE_READ : constant unsigned := 16#0000_0001#;
    FILE_SHARE_WRITE : constant unsigned := 16#0000_0002#;
    CREATE_NEW : constant unsigned := 1;
    FILE_ATTRIBUTE_NORMAL : constant unsigned := 16#0000_0080#;

    PAGE_READWRITE : constant unsigned := 4;
    FILE_MAP_ALL_ACCESS : constant unsigned := 16#000F_001F#;

    function GetStdHandle (nStdHandle : unsigned) return HANDLE;
    pragma Import (Stdcall, GetStdHandle, "GetStdHandle");

    function GetConsoleMode (hConsoleHandle : HANDLE; lpMode : access unsigned) return int;
    pragma Import (Stdcall, GetConsoleMode, "GetConsoleMode");

    function SetConsoleMode (hConsoleHandle : HANDLE; dwMode : unsigned) return int;
    pragma Import (Stdcall, SetConsoleMode, "SetConsoleMode");

    CP_UTF8 : constant unsigned := 65001;

    function GetConsoleOutputCP return unsigned;
    pragma Import (Stdcall, GetConsoleOutputCP, "GetConsoleOutputCP");

    function SetConsoleOutputCP (wCodePageID : unsigned) return int;
    pragma Import (Stdcall, SetConsoleOutputCP, "SetConsoleOutputCP");

    -- Code page of the console before the switch to UTF-8, 0 if not switched
    Previous_Code_Page : unsigned := 0;

    -- GNAT hands the command line over as UTF-8 and decodes it itself in GNAT.OS_Lib, so the W entry points get the same name in UTF-16
    -- A name that is not UTF-8 becomes empty, which every call below refuses
    function Wide (Path : in String) return wchar_array is
    begin
        return To_C (Ada.Strings.UTF_Encoding.Wide_Strings.Decode (Path));
    exception
        when Ada.Strings.UTF_Encoding.Encoding_Error =>
            return To_C ("");
    end Wide;

    function GetFileAttributesW (lpFileName : wchar_array) return unsigned;
    pragma Import (Stdcall, GetFileAttributesW, "GetFileAttributesW");

    function DeleteFileW (lpFileName : wchar_array) return int;
    pragma Import (Stdcall, DeleteFileW, "DeleteFileW");

    MOVEFILE_REPLACE_EXISTING : constant unsigned := 1;

    function MoveFileExW (lpExistingFileName : wchar_array; lpNewFileName : wchar_array; dwFlags : unsigned) return int;
    pragma Import (Stdcall, MoveFileExW, "MoveFileExW");

    function CreateFileW
       (lpFileName : wchar_array;
        dwDesiredAccess : unsigned;
        dwShareMode : unsigned;
        lpSecurityAttributes : System.Address;
        dwCreationDisposition : unsigned;
        dwFlagsAndAttributes : unsigned;
        hTemplateFile : HANDLE) return HANDLE;
    pragma Import (Stdcall, CreateFileW, "CreateFileW");

    function CreateFileMappingA
       (hFile : HANDLE;
        lpFileMappingAttributes : System.Address;
        flProtect : unsigned;
        dwMaximumSizeHigh : unsigned;
        dwMaximumSizeLow : unsigned;
        lpName : System.Address) return HANDLE;
    pragma Import (Stdcall, CreateFileMappingA, "CreateFileMappingA");

    function MapViewOfFile
       (hFileMappingObject : HANDLE;
        dwDesiredAccess : unsigned;
        dwFileOffsetHigh : unsigned;
        dwFileOffsetLow : unsigned;
        dwNumberOfBytesToMap : size_t) return System.Address;
    pragma Import (Stdcall, MapViewOfFile, "MapViewOfFile");

    function UnmapViewOfFile (lpBaseAddress : System.Address) return int;
    pragma Import (Stdcall, UnmapViewOfFile, "UnmapViewOfFile");

    function CloseHandle (hObject : HANDLE) return int;
    pragma Import (Stdcall, CloseHandle, "CloseHandle");

    -- The shared file and its mapping object, kept open while the file is mapped
    Shared_File : HANDLE := INVALID_HANDLE_VALUE;
    Mapping : HANDLE := System.Null_Address;

    --------------------------------------------------

    -- ProgramData is readable by every user
    function Ring_Buffer_Path return String is
        (Ada.Environment_Variables.Value ("PROGRAMDATA", "C:\ProgramData") & "\powerjoular");

#if PJ_DRIVERS then
    function No_Power_Source_Hint return String is
        ("On Windows, Energy Meter Interface (EMI) was not found or does not measure the processor." & ASCII.LF
         & "Install the PawnIO driver (https://pawnio.eu) and run this from a terminal with administrative rights,"
         & " or Hubblo's RAPL driver, which doesn't require admin rights.");
#else
    -- The Microsoft Store build, without the drivers (JOULARCORE_WINDOWS_DRIVERS=False)
    function No_Power_Source_Hint return String is
        ("On Windows, Energy Meter Interface (EMI) was not found or does not measure the processor." & ASCII.LF
         & "This edition reads the processor through EMI only, on Windows 11 with an Intel or AMD processor,"
         & " and not inside a virtual machine." & ASCII.LF
         & "More on https://joular.github.io/powerjoular/");
#end if;

    --------------------------------------------------

    function Enable_Terminal_Escapes return Boolean is
        Output : constant HANDLE := GetStdHandle (STD_OUTPUT_HANDLE);
        Mode : aliased unsigned := 0;
    begin
        -- Fails when the output is a file or a pipe
        if GetConsoleMode (Output, Mode'Access) = 0 then
            return False;
        end if;

        -- Older consoles refuse, and would print the escape sequences as text
        return SetConsoleMode (Output, Mode or ENABLE_VIRTUAL_TERMINAL_PROCESSING) /= 0;
    end Enable_Terminal_Escapes;

    -- Windows Terminal sets WT_SESSION. The older console may have no blocks in its font
    function Enable_Unicode_Output return Boolean is
    begin
        if not Ada.Environment_Variables.Exists ("WT_SESSION") then
            return False;
        end if;

        Previous_Code_Page := GetConsoleOutputCP;
        return SetConsoleOutputCP (CP_UTF8) /= 0;
    end Enable_Unicode_Output;

    -- The code page belongs to the console, which the shell keeps using once PowerJoular ends
    procedure Restore_Terminal is
        Ignored : int;
    begin
        if Previous_Code_Page /= 0 then
            Ignored := SetConsoleOutputCP (Previous_Code_Page);
        end if;
    end Restore_Terminal;

    --------------------------------------------------

    type COORD is
        record
            X, Y : short := 0;
        end record
        with Convention => C;

    type SMALL_RECT is
        record
            Left, Top, Right, Bottom : short := 0;
        end record
        with Convention => C;

    -- In this order, as in wincon.h
    type CONSOLE_SCREEN_BUFFER_INFO is
        record
            dwSize : COORD;
            dwCursorPosition : COORD;
            wAttributes : unsigned_short := 0;
            srWindow : SMALL_RECT;
            dwMaximumWindowSize : COORD;
        end record
        with Convention => C;

    function GetConsoleScreenBufferInfo
       (hConsoleOutput : HANDLE; lpConsoleScreenBufferInfo : access CONSOLE_SCREEN_BUFFER_INFO) return int;
    pragma Import (Stdcall, GetConsoleScreenBufferInfo, "GetConsoleScreenBufferInfo");

    -- The visible window, not the buffer, which holds the scrollback too
    procedure Terminal_Size (Columns, Rows : out Positive) is
        Info : aliased CONSOLE_SCREEN_BUFFER_INFO;
        Window : SMALL_RECT renames Info.srWindow;
    begin
        Columns := 80;
        Rows := 24;

        if GetConsoleScreenBufferInfo (GetStdHandle (STD_OUTPUT_HANDLE), Info'Access) /= 0
           and then Window.Right >= Window.Left and then Window.Bottom >= Window.Top
        then
            Columns := Integer (Window.Right) - Integer (Window.Left) + 1;
            Rows := Integer (Window.Bottom) - Integer (Window.Top) + 1;
        end if;
    end Terminal_Size;

    --------------------------------------------------

    -- Symbolic links and junctions are both reparse points
    function Is_Symbolic_Link (Path : in String) return Boolean is
        Attributes : constant unsigned := GetFileAttributesW (Wide (Path));
    begin
        return Attributes /= INVALID_FILE_ATTRIBUTES
               and then (Attributes and FILE_ATTRIBUTE_REPARSE_POINT) /= 0;
    end Is_Symbolic_Link;

    --------------------------------------------------

    -- Making a symbolic link takes administrator rights or developer mode on Windows, so it is only checked for before opening
    function Open_Output (Path : in String; Append : in Boolean) return GNAT.OS_Lib.File_Descriptor is
        Ignored : Boolean;
    begin
        if Is_Symbolic_Link (Path) then
            return GNAT.OS_Lib.Invalid_FD;
        end if;

        if Append then
            return GNAT.OS_Lib.Open_Append (Path, GNAT.OS_Lib.Text);
        end if;

        GNAT.OS_Lib.Delete_File (Path, Ignored);

        return GNAT.OS_Lib.Create_New_File (Path, GNAT.OS_Lib.Text);
    end Open_Output;

    --------------------------------------------------

    function Replace_File (From : in String; To : in String) return Boolean is
    begin
        return MoveFileExW (Wide (From), Wide (To), MOVEFILE_REPLACE_EXISTING) /= 0;
    end Replace_File;

    --------------------------------------------------

    procedure Close_Handles is
        Ignored : int;
    begin
        if Mapping /= System.Null_Address then
            Ignored := CloseHandle (Mapping);
            Mapping := System.Null_Address;
        end if;

        if Shared_File /= INVALID_HANDLE_VALUE then
            Ignored := CloseHandle (Shared_File);
            Shared_File := INVALID_HANDLE_VALUE;
        end if;
    end Close_Handles;

    --------------------------------------------------

    function Create_Shared_File (Path : in String; Size : in Positive) return System.Address is
        Name : constant wchar_array := Wide (Path);
        Mapped : System.Address;
        Ignored : int;
    begin
        -- Any user can create files in ProgramData, so a file left there could be a link
        -- CREATE_NEW makes sure the file is a new one and ours
        Ignored := DeleteFileW (Name);

        Shared_File :=
            CreateFileW
                (lpFileName => Name,
                 dwDesiredAccess => GENERIC_READ or GENERIC_WRITE,
                 dwShareMode => FILE_SHARE_READ or FILE_SHARE_WRITE,
                 lpSecurityAttributes => System.Null_Address,
                 dwCreationDisposition => CREATE_NEW,
                 dwFlagsAndAttributes => FILE_ATTRIBUTE_NORMAL,
                 hTemplateFile => System.Null_Address);

        if Shared_File = INVALID_HANDLE_VALUE then
            return System.Null_Address;
        end if;

        -- Mapping more bytes than the file holds grows the file to that size
        Mapping :=
            CreateFileMappingA
                (hFile => Shared_File,
                 lpFileMappingAttributes => System.Null_Address,
                 flProtect => PAGE_READWRITE,
                 dwMaximumSizeHigh => 0,
                 dwMaximumSizeLow => unsigned (Size),
                 lpName => System.Null_Address);

        if Mapping = System.Null_Address then
            Close_Handles;
            return System.Null_Address;
        end if;

        Mapped := MapViewOfFile (Mapping, FILE_MAP_ALL_ACCESS, 0, 0, size_t (Size));

        if Mapped = System.Null_Address then
            Close_Handles;
        end if;

        return Mapped;
    end Create_Shared_File;

    --------------------------------------------------

    procedure Unmap_Shared_File (Address : in System.Address; Size : in Positive) is
        pragma Unreferenced (Size);
        Ignored : int;
    begin
        Ignored := UnmapViewOfFile (Address);
        Close_Handles;
    end Unmap_Shared_File;

    --------------------------------------------------

    -- Windows ends a program through the console events GNAT.Ctrl_C already covers
    procedure Install_Stop_Handler (Handler : in Signal_Handler) is
        pragma Unreferenced (Handler);
    begin
        null;
    end Install_Stop_Handler;

    -- Ctrl+Z suspends nothing in a Windows console
    procedure Ignore_Suspend is null;

    --------------------------------------------------

    function GetConsoleProcessList (lpdwProcessList : System.Address; dwProcessCount : unsigned) return unsigned;
    pragma Import (Stdcall, GetConsoleProcessList, "GetConsoleProcessList");

    function GetConsoleWindow return System.Address;
    pragma Import (Stdcall, GetConsoleWindow, "GetConsoleWindow");

    STD_INPUT_HANDLE : constant unsigned := 16#FFFF_FFF6#; -- (DWORD) -10

    -- A console made for PowerJoular lists only it; a terminal lists its shell too. Zero: no console at all
    -- A program starting it in a console with no window (CREATE_NO_WINDOW), or with its input piped, would never send the Enter it waits for
    function Owns_Console return Boolean is
        Processes : array (1 .. 2) of unsigned := (others => 0);
        Mode : aliased unsigned := 0;
    begin
        return GetConsoleProcessList (Processes'Address, Processes'Length) = 1
               and then GetConsoleWindow /= System.Null_Address
               and then GetConsoleMode (GetStdHandle (STD_INPUT_HANDLE), Mode'Access) /= 0;
    end Owns_Console;

end PowerJoular.Platform;
