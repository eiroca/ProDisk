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
unit TestProDos;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testregistry, ProDos;

type
  TProDosTest = class(TTestCase)
  published
    procedure TestValidName;
    procedure TestGetSetName;
    procedure TestExtKnd;
    procedure TestTypeTables;
    procedure TestTypeIDs;
    procedure TestTypeSettings;
    procedure TestFileSize;
    procedure TestDates;
  end;

implementation

procedure TProDosTest.TestValidName;
begin
  AssertTrue(ValidName('A'));
  AssertTrue(ValidName('NEWDISK'));
  AssertTrue(ValidName('A1.B2'));
  AssertTrue(ValidName('abc'));
  AssertFalse(ValidName(''));
  AssertFalse(ValidName('1ABC'));
  AssertFalse(ValidName('ABC DEF'));
  AssertFalse(ValidName('ABCDEFGHIJKLMNOP'));
end;

procedure TProDosTest.TestGetSetName;
var
  Itm: TProDosItem;
begin
  FillChar(Itm, SizeOf(Itm), 0);
  SetName(@Itm, 'HELLO');
  AssertEquals(5, Itm.KndLen and $0F);
  AssertEquals('HELLO', GetName(@Itm));
  Itm.KndLen := $D0 or (Itm.KndLen and $0F);
  AssertEquals('HELLO', GetName(@Itm));
  SetName(@Itm, 'ABCDEFGHIJKLMNOP');
  AssertEquals(15, Itm.KndLen and $0F);
  AssertEquals('ABCDEFGHIJKLMNO', GetName(@Itm));
  AssertEquals($D0, Itm.KndLen and $F0);
end;

procedure TProDosTest.TestExtKnd;
begin
  ProDosPlatform := ppAll;
  ProDosTypeDisplay := tfExt;
  ProDosTypeExport := tfExt;
  AssertEquals('$$$', Knd2Ext(0));
  AssertEquals('TXT', Knd2Ext(4));
  AssertEquals('BIN', Knd2Ext(6));
  AssertEquals('SYS', Knd2Ext($FF));
  AssertEquals(4, integer(Ext2Knd('.TXT')));
  AssertEquals(4, integer(Ext2Knd('TXT')));
  AssertEquals(6, integer(Ext2Knd('.BIN')));
  AssertEquals(6, integer(Ext2Knd('.UNKNOWN')));
  AssertEquals(6, integer(Ext2Knd('')));
  AssertEquals($F0, integer(Ext2Knd('.CMD')));
  AssertEquals('Pascal code file', Knd2Description($02));
  AssertEquals('Apple ///', Knd2Mode($02));
  AssertEquals('GEOS system file', Knd2Description($80));
  AssertEquals('GEOS', Knd2Mode($80));
  AssertEquals('Apple IIgs application program', Knd2Description($B3));
  AssertEquals('Apple IIgs', Knd2Mode($B3));
  AssertEquals('SHK', Knd2Ext($E0));
  AssertEquals('PAS', Knd2Ext($EF));
  AssertEquals($E0, integer(Ext2Knd('.SHK')));
  AssertEquals($EF, integer(Ext2Knd('.PAR')));
  AssertEquals($EF, integer(Ext2Knd('.PAS')));
  AssertEquals($B3, integer(Ext2Knd('.S16')));
end;

procedure TProDosTest.TestTypeTables;
begin
  ProDosPlatform := ppAll;
  AssertEquals('SHK', Knd2Ext($E0));
  AssertEquals('PAS', Knd2Ext($EF));
  AssertEquals('PCD', Knd2Ext($02));
  AssertEquals('TXT', Knd2Ext($04));
  AssertEquals($04, integer(Ext2Knd('.TXT')));

  ProDosPlatform := ppAppleIII;
  AssertEquals('PAS', Knd2Ext($E0));
  AssertEquals('PAR', Knd2Ext($EF));
  AssertEquals('PCD', Knd2Ext($02));
  AssertEquals('TXT', Knd2Ext($04));
  AssertEquals($E0, integer(Ext2Knd('.PAS')));
  AssertEquals($EF, integer(Ext2Knd('.PAR')));

  ProDosPlatform := ppAppleII;
  AssertEquals('SHK', Knd2Ext($E0));
  AssertEquals('TXT', Knd2Ext($04));
  AssertEquals($E0, integer(Ext2Knd('.SHK')));
  AssertEquals(6, integer(Ext2Knd('.PCD')));
  AssertEquals('$02', Knd2Ext($02));

  ProDosPlatform := ppAppleIIgs;
  AssertEquals('S16', Knd2Ext($B3));
  AssertEquals($B3, integer(Ext2Knd('.S16')));
  AssertEquals('SHK', Knd2Ext($E0));
  AssertEquals('GES', Knd2Ext($80));
  AssertEquals('TXT', Knd2Ext($04));
  AssertEquals('$02', Knd2Ext($02));
  ProDosPlatform := ppAll;
end;

procedure TProDosTest.TestTypeIDs;
var
  i: integer;
begin
  for i := 0 to 255 do begin
    AssertEquals(Format('$%.2X', [i]), ProDosExtCore[i].ID);
    AssertEquals(Format('$%.2X', [i]), ProDosExtAppleII[i].ID);
    AssertEquals(Format('$%.2X', [i]), ProDosExtAppleIII[i].ID);
    AssertEquals(Format('$%.2X', [i]), ProDosExtAppleIIgs[i].ID);
  end;
  ProDosPlatform := ppAll;
  AssertEquals('$E0', ProDosTypeInfo($E0).ID);
  ProDosPlatform := ppAppleIII;
  AssertEquals('$E0', ProDosTypeInfo($E0).ID);
  AssertEquals('$02', ProDosTypeInfo($02).ID);
  ProDosPlatform := ppAll;
end;

procedure TProDosTest.TestTypeSettings;
begin
  ProDosPlatform := ppAll;
  ProDosTypeDisplay := tfExt;
  AssertEquals('TXT', Knd2TypeText($04));
  ProDosTypeDisplay := tfHex;
  AssertEquals('$04', Knd2TypeText($04));

  ProDosTypeExport := tfExt;
  AssertEquals('TXT', Knd2FileExt($04));
  ProDosTypeExport := tfHex;
  AssertEquals('$04', Knd2FileExt($04));
  AssertEquals($04, integer(Ext2Knd('.$04')));
  AssertEquals($E0, integer(Ext2Knd('.$E0')));

  ProDosTypeDisplay := tfExt;
  ProDosTypeExport := tfExt;
end;

procedure TProDosTest.TestFileSize;
var
  Itm: TProDosFileItem;
begin
  FillChar(Itm, SizeOf(Itm), 0);
  Itm.Size[0] := $34;
  Itm.Size[1] := $12;
  Itm.Size[2] := $00;
  AssertEquals($1234, ProDosFileSizeOf(@Itm));
  Itm.Size[2] := $01;
  AssertEquals($011234, ProDosFileSizeOf(@Itm));
  Itm.Size[0] := $FF;
  Itm.Size[1] := $FF;
  Itm.Size[2] := $FF;
  AssertEquals($FFFFFF, ProDosFileSizeOf(@Itm));
end;

procedure TProDosTest.TestDates;
var
  D: TProDosDate;
begin
  D := ConvertDate(EncodeDate(2026, 12, 11) + EncodeTime(23, 59, 0, 0));
  AssertEquals('2026-12-11 23:59', FormatProDosDate(D));
  D := ConvertDate(EncodeDate(1999, 1, 2) + EncodeTime(0, 0, 0, 0));
  AssertEquals('1999-01-02', FormatProDosDate(D));
  D := ConvertDate(EncodeDate(2000, 1, 2) + EncodeTime(3, 4, 0, 0));
  AssertEquals('2000-01-02 03:04', FormatProDosDate(D));
  D.date := 0;
  D.time := 0;
  AssertEquals('', FormatProDosDate(D));
end;

initialization
  RegisterTest(TProDosTest);

end.
