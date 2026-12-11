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
unit TestCliProDos;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testregistry, uProDos, FileSys, ProDosFS;

type
  TCliProDosTest = class(TTestCase)
  published
    procedure TestSplitFileName;
  end;

  TCliProDosIntegrationTest = class(TTestCase)
  published
    procedure TestReadVolumeCreatedByLibrary;
  end;

implementation

procedure TCliProDosTest.TestSplitFileName;
var
  Dir, Nam, Ext: string;
begin
  SplitFileName('/tmp/dir/file.bin', Dir, Nam, Ext);
  AssertEquals('/tmp/dir', Dir);
  AssertEquals('file.bin', Nam);
  AssertEquals('.bin', Ext);
  SplitFileName('file.txt', Dir, Nam, Ext);
  AssertEquals('', Dir);
  AssertEquals('file.txt', Nam);
  AssertEquals('.txt', Ext);
end;

procedure TCliProDosIntegrationTest.TestReadVolumeCreatedByLibrary;
var
  TempDir, Image: string;
  Vol: TProDosVolume;
  Root: TProDosDirectory;
  F: TFSFile;
  Disk: TProDosDisk;
  Name: TNameStr;
  Item: TFileItem;
  S: string;
  Size: longint;
begin
  TempDir := IncludeTrailingPathDelimiter(GetTempDir) + 'prodisk-cli-tests-' + IntToStr(GetProcessID);
  ForceDirectories(TempDir);
  Image := IncludeTrailingPathDelimiter(TempDir) + 'cli.hdv';
  try
    Vol := TProDosVolume.Create;
    try
      Vol.FilePath := Image;
      Vol.Init(280);
      Vol.Close;
      Vol.Active := True;
      Root := Vol.GetProDosRoot;
      try
        F := Root.NewFile('HELLO.TXT');
        try
          S := 'CLI integration';
          F.Write(S[1], Length(S));
          F.Close;
        finally
          F.Free;
        end;
      finally
        Root.Free;
      end;
      Vol.Active := False;
    finally
      Vol.Free;
    end;

    FillChar(Disk, SizeOf(Disk), 0);
    uProDos.OpenDisk(Disk, Image);
    try
      uProDos.OpenDir(Disk, 2);
      Name := 'HELLO.TXT';
      AssertTrue(uProDos.GetFileName(Disk, Name, Item));
      AssertEquals($10, Item.KndLen and $F0);
      AssertEquals($04, Item.Kind);
      Size := (longint(Item.Size[2]) * 256 + Item.Size[1]) * 256 + Item.Size[0];
      AssertEquals(Length(S), Size);
    finally
      uProDos.CloseDisk(Disk);
    end;
  finally
    if FileExists(Image) then begin
      SysUtils.DeleteFile(Image);
    end;
    RemoveDir(TempDir);
  end;
end;

initialization
  RegisterTest(TCliProDosTest);
  RegisterTest(TCliProDosIntegrationTest);

end.
