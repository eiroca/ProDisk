(* GPL > 3.0
Copyright (C) 1996-2026 eIrOcA Enrico Croce & Simona Burzio

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.  If not, see <http://www.gnu.org/licenses/>.
*)
(*
 @author(Enrico Croce)
*)
unit uGuiConfig;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Graphics, ProDos;

var
  DirectoryColor: TColor = clNavy;
  FileColor: TColor = clWindowText;

procedure DefaultGuiConfig;
procedure LoadGuiConfig;
procedure SaveGuiConfig;
function GuiConfigFile: string;

implementation

uses
  IniFiles;

function GuiConfigFile: string;
begin
  Result := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) + 'ProDiskGUI.ini';
end;

procedure DefaultGuiConfig;
begin
  DirectoryColor := clNavy;
  FileColor := clWindowText;
  ProDosPlatform := ppAll;
  ProDosTypeDisplay := tfExt;
  ProDosTypeExport := tfExt;
end;

procedure LoadGuiConfig;
var
  Ini: TIniFile;
begin
  DefaultGuiConfig;
  if not FileExists(GuiConfigFile) then begin
    exit;
  end;
  Ini := TIniFile.Create(GuiConfigFile);
  try
    DirectoryColor := TColor(Ini.ReadInteger('Colors', 'Directory', integer(DirectoryColor)));
    FileColor := TColor(Ini.ReadInteger('Colors', 'File', integer(FileColor)));
    ProDosPlatform := TProDosPlatform(Ini.ReadInteger('Types', 'Platform', integer(ProDosPlatform)));
    if (Ord(ProDosPlatform) < Ord(Low(TProDosPlatform))) or (Ord(ProDosPlatform) > Ord(High(TProDosPlatform))) then begin
      ProDosPlatform := ppAll;
    end;
    ProDosTypeDisplay := TProDosTypeFormat(Ini.ReadInteger('Types', 'Display', integer(ProDosTypeDisplay)));
    if (Ord(ProDosTypeDisplay) < Ord(Low(TProDosTypeFormat))) or (Ord(ProDosTypeDisplay) > Ord(High(TProDosTypeFormat)))
    then begin
      ProDosTypeDisplay := tfExt;
    end;
    ProDosTypeExport := TProDosTypeFormat(Ini.ReadInteger('Types', 'Export', integer(ProDosTypeExport)));
    if (Ord(ProDosTypeExport) < Ord(Low(TProDosTypeFormat))) or (Ord(ProDosTypeExport) > Ord(High(TProDosTypeFormat))) then
    begin
      ProDosTypeExport := tfExt;
    end;
  finally
    Ini.Free;
  end;
end;

procedure SaveGuiConfig;
var
  Ini: TIniFile;
begin
  ForceDirectories(ExtractFileDir(GuiConfigFile));
  Ini := TIniFile.Create(GuiConfigFile);
  try
    Ini.WriteInteger('Colors', 'Directory', integer(DirectoryColor));
    Ini.WriteInteger('Colors', 'File', integer(FileColor));
    Ini.WriteInteger('Types', 'Platform', Ord(ProDosPlatform));
    Ini.WriteInteger('Types', 'Display', Ord(ProDosTypeDisplay));
    Ini.WriteInteger('Types', 'Export', Ord(ProDosTypeExport));
  finally
    Ini.Free;
  end;
end;

end.
