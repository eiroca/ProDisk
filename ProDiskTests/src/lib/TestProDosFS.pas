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
unit TestProDosFS;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testregistry, FileSys, ProDos, ProDosFS;

type
  TProDosFSTest = class(TTestCase)
  private
    FTempDir: string;
    FImage: string;
    FVol: TProDosVolume;
    procedure NewVolume(ABlocks: integer = 800);
    procedure CreateHostFile(const AName: string; ASize: integer; ASeed: byte);
    procedure RemoveTempDir;
    procedure CheckWriteReadFile(ASize, ABlocks, AStorageKind, AExpectedSizBlk: integer);
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestCreateAndReopenVolume;
    procedure TestMaxVolume;
    procedure TestRenameVolume;
    procedure TestEmptyDirectoryListing;
    procedure TestFileWriteRead;
    procedure TestSeek;
    procedure TestImportExport;
    procedure TestTreeFile;
    procedure TestRenameAndDelete;
    procedure TestDeleteNonEmptyDirectory;
    procedure TestFindFirstNext;
    procedure TestFreeBlocks;
    procedure TestWriteReadFile200;
    procedure TestWriteReadFile2000;
    procedure TestWriteReadFile2000000;
  end;

implementation

function HostFileSize(const AName: string): int64;
var
  FS: TFileStream;
begin
  FS := TFileStream.Create(AName, fmOpenRead or fmShareDenyNone);
  try
    Result := FS.Size;
  finally
    FS.Free;
  end;
end;

function ReadHostFile(const AName: string): TBytes;
var
  FS: TFileStream;
begin
  FS := TFileStream.Create(AName, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, FS.Size);
    if Length(Result) > 0 then begin
      FS.ReadBuffer(Result[0], Length(Result));
    end;
  finally
    FS.Free;
  end;
end;

function BytesToString(const AData: TBytes): string;
begin
  SetLength(Result, Length(AData));
  if Length(AData) > 0 then begin
    Move(AData[0], Result[1], Length(AData));
  end;
end;

procedure TProDosFSTest.SetUp;
begin
  FTempDir := IncludeTrailingPathDelimiter(GetTempDir) + 'prodisk-tests-' + IntToStr(GetProcessID) +
    '-' + IntToStr(Random(1000000));
  ForceDirectories(FTempDir);
  FImage := IncludeTrailingPathDelimiter(FTempDir) + 'test.hdv';
  FVol := TProDosVolume.Create;
end;

procedure TProDosFSTest.TearDown;
begin
  if FVol <> nil then begin
    try
      if FVol.Active then begin
        FVol.Active := False;
      end;
    except
    end;
    FVol.Free;
    FVol := nil;
  end;
  RemoveTempDir;
end;

procedure TProDosFSTest.RemoveTempDir;
var
  SR: TSearchRec;
  Path: string;
begin
  if not DirectoryExists(FTempDir) then begin
    exit;
  end;
  Path := IncludeTrailingPathDelimiter(FTempDir) + '*';
  if SysUtils.FindFirst(Path, faAnyFile, SR) = 0 then begin
    try
      repeat
        if (SR.Name <> '.') and (SR.Name <> '..') then begin
          if (SR.Attr and faDirectory) <> 0 then begin
            RemoveDir(IncludeTrailingPathDelimiter(FTempDir) + SR.Name);
          end
          else begin
            SysUtils.DeleteFile(IncludeTrailingPathDelimiter(FTempDir) + SR.Name);
          end;
        end;
      until SysUtils.FindNext(SR) <> 0;
    finally
      SysUtils.FindClose(SR);
    end;
  end;
  RemoveDir(FTempDir);
end;

procedure TProDosFSTest.NewVolume(ABlocks: integer);
begin
  FVol.FilePath := FImage;
  FVol.Init(ABlocks - 1);
  FVol.Close;
  FVol.Active := True;
end;

procedure TProDosFSTest.CreateHostFile(const AName: string; ASize: integer; ASeed: byte);
var
  FS: TFileStream;
  Data: TBytes;
  i: integer;
begin
  SetLength(Data, ASize);
  for i := 0 to ASize - 1 do begin
    Data[i] := byte((i + ASeed) mod 251);
  end;
  FS := TFileStream.Create(AName, fmCreate);
  try
    if ASize > 0 then begin
      FS.WriteBuffer(Data[0], ASize);
    end;
  finally
    FS.Free;
  end;
end;

procedure TProDosFSTest.TestCreateAndReopenVolume;
var
  blocks: integer;
begin
  blocks := 280;
  NewVolume(blocks);
  AssertEquals('NEWDISK', FVol.Header.Name);
  AssertEquals(blocks - 1, integer(FVol.Header.Info.TotalBlk));
  AssertEquals(blocks, FVol.VBM.TotalBlocks);
  AssertEquals(blocks - 7, FVol.VBM.FreeBlocks);
  AssertEquals(blocks * 512, HostFileSize(FImage));
  FVol.Active := False;
  FVol.Active := True;
  AssertEquals('NEWDISK', FVol.Header.Name);
  AssertEquals(blocks, FVol.VBM.TotalBlocks);
  AssertEquals(blocks - 7, FVol.VBM.FreeBlocks);
end;

procedure TProDosFSTest.TestMaxVolume;
var
  blocks: integer;
begin
  blocks := 65536;
  NewVolume(blocks);
  AssertEquals(blocks - 1, integer(FVol.Header.Info.TotalBlk));
  AssertEquals(blocks, FVol.VBM.TotalBlocks);
  AssertEquals(blocks - 22, FVol.VBM.FreeBlocks);
  AssertEquals(blocks * 512, HostFileSize(FImage));
  FVol.Active := False;
  FVol.Active := True;
  AssertEquals('NEWDISK', FVol.Header.Name);
  AssertEquals(blocks, FVol.VBM.TotalBlocks);
  AssertEquals(blocks - 22, FVol.VBM.FreeBlocks);
end;

procedure TProDosFSTest.TestRenameVolume;
begin
  NewVolume(280);
  FVol.Header.Rename('TESTVOL');
  AssertEquals('TESTVOL', FVol.Header.Name);
  FVol.Active := False;
  FVol.Active := True;
  AssertEquals('TESTVOL', FVol.Header.Name);
end;

procedure TProDosFSTest.TestEmptyDirectoryListing;
var
  Root, Sub: TProDosDirectory;
  Itm: TProDosItem;
  SearchRec: TObject;
begin
  NewVolume(280);
  Root := FVol.GetProDosRoot;
  try
    AssertEquals(0, Root.Info.NumItem);
    Root.MkDir('EMPTY');
    AssertTrue(Root.FindItemByName('EMPTY', Itm));
    AssertEquals($D0, Itm.KndLen and $F0);
    Sub := TProDosDirectory.Create(FVol, PProDosFileItem(@Itm)^.PosBlk);
    try
      AssertEquals('EMPTY', Sub.Name);
      AssertEquals(0, Sub.Info.NumItem);
      AssertEquals($E0, Sub.Info.KndLen and $F0);
      SearchRec := nil;
      AssertNull(Sub.FindFirst(SearchRec));
      Sub.FindClose(SearchRec);
    finally
      Sub.Free;
    end;
    Root.CdDir('EMPTY');
    AssertEquals('EMPTY', Root.Name);
    Root.CdUp;
    AssertEquals('NEWDISK', Root.Name);
  finally
    Root.Free;
  end;
end;

procedure TProDosFSTest.TestFileWriteRead;
var
  Root: TProDosDirectory;
  F: TProDosFile;
  Itm: TProDosItem;
  S, ReadBack: string;
  Buf: TBytes;
begin
  NewVolume(280);
  Root := FVol.GetProDosRoot;
  try
    F := TProDosFile(Root.NewFile('HELLO.TXT'));
    try
      S := 'Hello, ProDOS!';
      F.Write(S[1], Length(S));
      F.Close;
    finally
      F.Free;
    end;
    AssertTrue(Root.FindItemByName('HELLO.TXT', Itm));
    AssertEquals($10, Itm.KndLen and $F0);
    AssertEquals(4, integer(PProDosFileItem(@Itm)^.Kind));
    AssertEquals(0, integer(PProDosFileItem(@Itm)^.AuxBit));
    AssertEquals(Length(S), ProDosFileSizeOf(PProDosFileItem(@Itm)));
    F := TProDosFile.Create(Root, PProDosFileItem(@Itm)^);
    try
      F.Open;
      SetLength(Buf, F.FileSize);
      if Length(Buf) > 0 then begin
        F.Read(Buf[0], Length(Buf));
      end;
      ReadBack := BytesToString(Buf);
      AssertEquals(S, ReadBack);
    finally
      F.Close;
      F.Free;
    end;
  finally
    Root.Free;
  end;
end;

procedure TProDosFSTest.TestSeek;
var
  Root: TProDosDirectory;
  F: TProDosFile;
  Itm: TProDosItem;
  S: string;
  Buf: TBytes;
begin
  NewVolume(280);
  Root := FVol.GetProDosRoot;
  try
    F := TProDosFile(Root.NewFile('SEEK.TXT'));
    try
      S := '0123456789';
      F.Write(S[1], Length(S));
      F.Close;
    finally
      F.Free;
    end;
    AssertTrue(Root.FindItemByName('SEEK.TXT', Itm));
    F := TProDosFile.Create(Root, PProDosFileItem(@Itm)^);
    try
      F.Open;
      SetLength(Buf, 2);
      F.Seek(smBegin, 3);
      F.Read(Buf[0], 2);
      AssertEquals('34', BytesToString(Buf));
      F.Seek(smEnd, 2);
      F.Read(Buf[0], 2);
      AssertEquals('89', BytesToString(Buf));
      SetLength(Buf, 3);
      F.Seek(smCurrent, -3);
      F.Read(Buf[0], 3);
      AssertEquals('789', BytesToString(Buf));
    finally
      F.Close;
      F.Free;
    end;
  finally
    Root.Free;
  end;
end;

procedure TProDosFSTest.TestImportExport;
var
  Root: TProDosDirectory;
  Itm: TProDosItem;
  HostIn, HostOut: string;
begin
  NewVolume(800);
  HostIn := IncludeTrailingPathDelimiter(FTempDir) + 'IMPORT.BIN';
  HostOut := IncludeTrailingPathDelimiter(FTempDir) + 'EXPORT.BIN';
  CreateHostFile(HostIn, 2000, 7);
  Root := FVol.GetProDosRoot;
  try
    Root.ImportFile(HostIn);
    AssertTrue(Root.FindItemByName('IMPORT.BIN', Itm));
    AssertEquals($20, Itm.KndLen and $F0);
    AssertEquals(2000, ProDosFileSizeOf(PProDosFileItem(@Itm)));
    AssertEquals(5, integer(PProDosFileItem(@Itm)^.SizBlk));
    Root.ExportFile(Itm, HostOut);
    AssertEquals(int64(2000), HostFileSize(HostOut));
    AssertEquals(BytesToString(ReadHostFile(HostIn)),
      BytesToString(ReadHostFile(HostOut)));
  finally
    Root.Free;
  end;
end;

procedure TProDosFSTest.TestTreeFile;
var
  Root: TProDosDirectory;
  Itm: TProDosItem;
  HostIn, HostOut: string;
begin
  NewVolume(800);
  HostIn := IncludeTrailingPathDelimiter(FTempDir) + 'TREE.BIN';
  HostOut := IncludeTrailingPathDelimiter(FTempDir) + 'TREE-OUT.BIN';
  CreateHostFile(HostIn, 140000, 11);
  Root := FVol.GetProDosRoot;
  try
    Root.ImportFile(HostIn);
    AssertTrue(Root.FindItemByName('TREE.BIN', Itm));
    AssertEquals($30, Itm.KndLen and $F0);
    AssertEquals(140000, ProDosFileSizeOf(PProDosFileItem(@Itm)));
    AssertEquals(277, integer(PProDosFileItem(@Itm)^.SizBlk));
    Root.ExportFile(Itm, HostOut);
    AssertEquals(int64(140000), HostFileSize(HostOut));
    AssertEquals(BytesToString(ReadHostFile(HostIn)),
      BytesToString(ReadHostFile(HostOut)));
  finally
    Root.Free;
  end;
end;

procedure TProDosFSTest.TestRenameAndDelete;
var
  Root, Sub: TProDosDirectory;
  F: TProDosFile;
  Itm: TProDosItem;
  S: string;
begin
  NewVolume(280);
  Root := FVol.GetProDosRoot;
  try
    Root.MkDir('OLD');
    AssertTrue(Root.FindItemByName('OLD', Itm));
    Sub := TProDosDirectory.Create(FVol, PProDosFileItem(@Itm)^.PosBlk);
    try
      AssertEquals('OLD', Sub.Name);
    finally
      Sub.Free;
    end;
    Root.RenameItem('OLD', 'NEW');
    AssertFalse(Root.FindItemByName('OLD', Itm));
    AssertTrue(Root.FindItemByName('NEW', Itm));
    Sub := TProDosDirectory.Create(FVol, PProDosFileItem(@Itm)^.PosBlk);
    try
      AssertEquals('NEW', Sub.Name);
    finally
      Sub.Free;
    end;
    Root.DeleteItem('NEW');
    AssertFalse(Root.FindItemByName('NEW', Itm));

    F := TProDosFile(Root.NewFile('A.TXT'));
    try
      S := 'rename me';
      F.Write(S[1], Length(S));
      F.Close;
    finally
      F.Free;
    end;
    Root.RenameItem('A.TXT', 'B.TXT');
    AssertFalse(Root.FindItemByName('A.TXT', Itm));
    AssertTrue(Root.FindItemByName('B.TXT', Itm));
    Root.DeleteItem('B.TXT');
    AssertFalse(Root.FindItemByName('B.TXT', Itm));
  finally
    Root.Free;
  end;
end;

procedure TProDosFSTest.TestDeleteNonEmptyDirectory;
var
  Root, Sub: TProDosDirectory;
  F: TProDosFile;
  Itm: TProDosItem;
  S: string;
begin
  NewVolume(280);
  Root := FVol.GetProDosRoot;
  try
    Root.MkDir('DIR');
    AssertTrue(Root.FindItemByName('DIR', Itm));
    Sub := TProDosDirectory.Create(FVol, PProDosFileItem(@Itm)^.PosBlk);
    try
      F := TProDosFile(Sub.NewFile('X.TXT'));
      try
        S := 'x';
        F.Write(S[1], 1);
        F.Close;
      finally
        F.Free;
      end;
    finally
      Sub.Free;
    end;
    try
      Root.DeleteItem('DIR');
      Fail('Deleting a non-empty directory should fail');
    except
      on E: EFSDirError do begin
        AssertTrue(Pos('not empty', LowerCase(E.Message)) > 0);
      end;
    end;
  finally
    Root.Free;
  end;
end;

procedure TProDosFSTest.TestFindFirstNext;
var
  Root: TProDosDirectory;
  F: TProDosFile;
  E: TFSEntry;
  SearchRec: TObject;
  Files, Dirs: integer;
  S: string;
begin
  NewVolume(280);
  Root := FVol.GetProDosRoot;
  try
    Root.MkDir('SUB');
    F := TProDosFile(Root.NewFile('A.TXT'));
    try
      S := 'a';
      F.Write(S[1], 1);
      F.Close;
    finally
      F.Free;
    end;
    Files := 0;
    Dirs := 0;
    SearchRec := nil;
    E := Root.FindFirst(SearchRec);
    try
      while E <> nil do begin
        if E is TProDosFile then begin
          AssertEquals('A.TXT', E.Name);
          Inc(Files);
        end
        else if E is TProDosDirectory then begin
          AssertEquals('SUB', E.Name);
          Inc(Dirs);
        end;
        E.Free;
        E := Root.FindNext(SearchRec);
      end;
    finally
      Root.FindClose(SearchRec);
    end;
    AssertEquals(1, Files);
    AssertEquals(1, Dirs);
  finally
    Root.Free;
  end;
end;

procedure TProDosFSTest.TestFreeBlocks;
var
  Root: TProDosDirectory;
  F: TProDosFile;
  Initial: integer;
  S: string;
begin
  NewVolume(280);
  Initial := FVol.VBM.FreeBlocks;
  AssertEquals(280 - 7, Initial);
  Root := FVol.GetProDosRoot;
  try
    Root.MkDir('DIR');
    AssertEquals(Initial - 1, FVol.VBM.FreeBlocks);
    Root.DeleteItem('DIR');
    AssertEquals(Initial, FVol.VBM.FreeBlocks);
    F := TProDosFile(Root.NewFile('F.TXT'));
    try
      S := 'x';
      F.Write(S[1], 1);
      F.Close;
    finally
      F.Free;
    end;
    AssertEquals(Initial - 1, FVol.VBM.FreeBlocks);
    Root.DeleteItem('F.TXT');
    AssertEquals(Initial, FVol.VBM.FreeBlocks);
  finally
    Root.Free;
  end;
end;

procedure TProDosFSTest.CheckWriteReadFile(ASize, ABlocks, AStorageKind, AExpectedSizBlk: integer);
var
  Root: TProDosDirectory;
  F: TProDosFile;
  Itm: TProDosItem;
  Data, ReadBack: TBytes;
  i, FreeBefore, FreeAfterWrite: integer;
begin
  NewVolume(ABlocks);
  FreeBefore := FVol.VBM.FreeBlocks;
  AssertTrue('Volume too small for the test file', FreeBefore > AExpectedSizBlk);

  SetLength(Data, ASize);
  for i := 0 to ASize - 1 do begin
    Data[i] := byte((i * 7 + ASize) mod 251);
  end;

  Root := FVol.GetProDosRoot;
  try
    F := TProDosFile(Root.NewFile('DATA.BIN'));
    try
      F.Write(Data[0], ASize);
      F.Close;
    finally
      F.Free;
    end;
    AssertTrue('File not found after write', Root.FindItemByName('DATA.BIN', Itm));
    AssertEquals('File size', ASize, ProDosFileSizeOf(PProDosFileItem(@Itm)));
    AssertEquals('Storage type', AStorageKind, (Itm.KndLen and $F0) shr 4);
    AssertEquals('Used blocks (SizBlk)', AExpectedSizBlk, integer(PProDosFileItem(@Itm)^.SizBlk));
    FreeAfterWrite := FVol.VBM.FreeBlocks;
    AssertEquals('Free blocks after write', FreeBefore - AExpectedSizBlk, FreeAfterWrite);
  finally
    Root.Free;
  end;

  (* Close and reopen the volume: data and bitmap must be persisted *)
  FVol.Active := False;
  FVol.Active := True;
  AssertEquals('Free blocks after reopen', FreeAfterWrite, FVol.VBM.FreeBlocks);
  Root := FVol.GetProDosRoot;
  try
    AssertTrue('File not found after reopen', Root.FindItemByName('DATA.BIN', Itm));
    AssertEquals('File size after reopen', ASize, ProDosFileSizeOf(PProDosFileItem(@Itm)));
    F := TProDosFile.Create(Root, PProDosFileItem(@Itm)^);
    try
      F.Open;
      AssertEquals('FileSize after reopen', ASize, F.FileSize);
      SetLength(ReadBack, ASize);
      F.Read(ReadBack[0], ASize);
    finally
      F.Close;
      F.Free;
    end;
    AssertTrue('File content mismatch', CompareMem(@Data[0], @ReadBack[0], ASize));
    Root.DeleteItem('DATA.BIN');
    AssertEquals('Free blocks after delete', FreeBefore, FVol.VBM.FreeBlocks);
  finally
    Root.Free;
  end;
end;

procedure TProDosFSTest.TestWriteReadFile200;
begin
  (* 200 bytes: seedling file, one data block *)
  CheckWriteReadFile(200, 280, 1, 1);
end;

procedure TProDosFSTest.TestWriteReadFile2000;
begin
  (* 2000 bytes: sapling file, 4 data blocks + 1 index block *)
  CheckWriteReadFile(2000, 280, 2, 1 + 4);
end;

procedure TProDosFSTest.TestWriteReadFile2000000;
begin
  (* 2000000 bytes: tree file, 3907 data blocks + 16 index blocks + 1 master index *)
  CheckWriteReadFile(2000000, 5000, 3, 1 + 3907 + 16);
end;

initialization
  Randomize;
  RegisterTest(TProDosFSTest);

end.
