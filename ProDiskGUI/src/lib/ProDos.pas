(* GPL > 3.0
Copyright (C) 1996-2008 eIrOcA Enrico Croce & Simona Burzio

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
unit ProDos;

{$MODE Delphi}

interface

const
  BlockSize = 512;
  RootBlock = 2;
  VBMBlock = 6;

type
  PBlock = ^TBlock;
  TBlock = array[0..BlockSize - 1] of uint8;

  PProDosDate = ^TProDosDate;

  TProDosDate = packed record
    date: array[0..1] of uint8;
    time: array[0..1] of uint8;
  end;

  PProDosChain = ^TProDosChain;

  TProDosChain = packed record
    PrvBlk: uint16;
    NxtBlk: uint16;
  end;

  PProDosName = ^TProDosName;
  TProDosName = packed array[1..15] of ansichar;

  PProDosVolItem = ^TProDosVolItem;

  TProDosVolItem = packed record
    KndLen: uint8;
    VolName: TProDosName;
    UnUsed: packed array[0..7] of uint8;
    CreaDate: TProDosDate;
    VerPro: uint8;
    MinPro: uint8;
    Access: uint8;
    ItmLen: uint8;
    ItmInBlk: uint8;
    NumItem: uint16;
    VBMBlk: uint16;
    TotalBlk: uint16;
  end;

  PProDosDirItem = ^TProDosDirItem;

  TProDosDirItem = packed record
    KndLen: uint8;
    SubName: TProDosName;
    UnUsed: packed array[0..7] of uint8;
    CreaDate: TProDosDate;
    VerPro: uint8;
    MinPro: uint8;
    Access: uint8;
    ItmLen: uint8;
    ItmInBlk: uint8;
    NumItem: uint16;
    PrntBlk: uint16;
    PrntPos: uint8;
    PrntItSz: uint8;
  end;

  PProDosFileItem = ^TProDosFileItem;

  TProDosFileItem = packed record
    KndLen: uint8;
    FileName: TProDosName;
    Kind: uint8;
    PosBlk: uint16;
    SizBlk: uint16;
    Size: packed array[0..2] of uint8;
    CreaDate: TProDosDate;
    VerPro: uint8;
    MinPro: uint8;
    Access: uint8;
    AuxBit: uint16;
    ModiDate: TProDosDate;
    NumBlk: uint16;
  end;

  PProDosItem = ^TProDosItem;

  TProDosItem = packed record
    KndLen: uint8;
    Name: TProDosName;
    UnUsed: packed array[0..22] of uint8;
  end;

  TProDosMultiItem = packed record
    case integer of
      0: (info: TProDosItem);
      1: (FileItem: TProDosFileItem);
      $F: (volume: TProDosVolItem);
      $E: (dir: TProDosDirItem);
  end;

  PDirBlock = ^TDirBlock;

  TDirBlock = packed record
    prvBlk: uint16;
    nxtBlk: uint16;
    items: array[1..13] of TProDosMultiItem;
    filler: uint8;
  end;


const
  af_Delete = 128;
  af_Rename = 64;
  af_Modify = 32;
  af_Write = 2;
  af_Read = 1;

const
  ProDosExt: array[0..255] of string = (
    '$$$', 'BAD', '$02', '$03', 'TXT', '$05', 'BIN', '$07',
    '$08', '$09', '$0A', '$0B', '$0C', '$0D', '$0E', 'DIR',
    '$10', '$11', '$12', '$13', '$14', '$15', '$16', '$17',
    '$18', 'ADB', 'AWP', 'ASP', '$1C', '$1D', '$1E', '$1F',
    '$20', '$21', '$22', '$23', '$24', '$25', '$26', '$27',
    '$28', '$29', '$2A', '$2B', '$2C', '$2D', '$2E', '$2F',
    '$30', '$31', '$32', '$33', '$34', '$35', '$36', '$37',
    '$38', '$39', '$3A', '$3B', '$3C', '$3D', '$3E', '$3F',
    '$40', '$41', '$42', '$43', '$44', '$45', '$46', '$47',
    '$48', '$49', '$4A', '$4B', '$4C', '$4D', '$4E', '$4F',
    '$50', '$51', '$52', '$53', '$54', '$55', '$56', '$57',
    '$58', '$59', '$5A', '$5B', '$5C', '$5D', '$5E', '$5F',
    '$60', '$61', '$62', '$63', '$64', '$65', '$66', '$67',
    '$68', '$69', '$6A', '$6B', '$6C', '$6D', '$6E', '$6F',
    '$70', '$71', '$72', '$73', '$74', '$75', '$76', '$77',
    '$78', '$79', '$7A', '$7B', '$7C', '$7D', '$7E', '$7F',
    '$80', '$81', '$82', '$83', '$84', '$85', '$86', '$87',
    '$88', '$89', '$8A', '$8B', '$8C', '$8D', '$8E', '$8F',
    '$90', '$91', '$92', '$93', '$94', '$95', '$96', '$97',
    '$98', '$99', '$9A', '$9B', '$9C', '$9D', '$9E', '$9F',
    '$A0', '$A1', '$A2', '$A3', '$A4', '$A5', '$A6', '$A7',
    '$A8', '$A9', '$AA', '$AB', '$AC', '$AD', '$AE', '$AF',
    '$B0', '$B1', '$B2', '$B3', '$B4', '$B5', '$B6', '$B7',
    '$B8', '$B9', '$BA', '$BB', '$BC', '$BD', '$BE', '$BF',
    '$C0', '$C1', '$C2', '$C3', '$C4', '$C5', '$C6', '$C7',
    '$C8', '$C9', '$CA', '$CB', '$CC', '$CD', '$CE', '$CF',
    '$D0', '$D1', '$D2', '$D3', '$D4', '$D5', '$D6', '$D7',
    '$D8', '$D9', '$DA', '$DB', '$DC', '$DD', '$DE', '$DF',
    'SHK', '$E1', '$E2', '$E3', '$E4', '$E5', '$E6', '$E7',
    '$E8', '$E9', '$EA', '$EB', '$EC', '$ED', '$EE', 'PAS',
    'CMD', '$F1', '$F2', '$F3', '$F4', '$F5', '$F6', '$F7',
    '$F8', '$F9', 'INT', 'IVR', 'BAS', 'VAR', 'REL', 'SYS');

function GetName(Itm: PProDosItem): string;
procedure SetName(Itm: PProDosItem; aName: string);

function Ext2Knd(Ext: string): uint8;
function Knd2Ext(Kind: uint8): string;

function MsDosName(Itm: PProDosFileItem; const ADir: string = ''): string;

function ConvertDate(d: double): TProDosDate;
function ProdosFileSizeOf(Itm: PProDosFileItem): longint;
function FormatProdosDate(const ADate: TProDosDate): string;

function ValidName(const aName: string): boolean;

procedure DumpDirBlock(const blk: TBlock);

implementation

uses
  SysUtils;

function ProdosFileSizeOf(Itm: PProDosFileItem): longint;
begin
  Result := (longint(Itm^.Size[2]) * 256 + Itm^.Size[1]) * 256 + Itm^.Size[0];
end;


function ConvertDate(d: double): TProDosDate;
var
  Year, Month, Day: uint16;
  hh, mm, se, ms: uint16;
  date, time: word;
begin
  DecodeDate(d, Year, Month, Day);
  DecodeTime(d, hh, mm, se, ms);
  if Year >= 2000 then begin
    Dec(Year, 2000);
  end
  else begin
    Dec(year, 1900);
  end;
  Year := Year and $7F;
  date := Year shl 9 + Month shl 5 + Day;
  time := hh shl 8 + mm;
  Result.date[0] := date and $FF;
  Result.date[1] := date shr 8;
  Result.time[0] := time and $FF;
  Result.time[1] := time shr 8;
end;

function FormatProdosDate(const ADate: TProDosDate): string;
var
  date: word;
  time: word;
  yy, mo, dd, hh, mm: word;
begin
  date := ADate.date[0] + 256 * ADate.date[1];
  if (date = 0) then begin
    Result := '';
    exit;
  end;
  dd := date and $1F;
  mo := (date shr 5) and $0F;
  yy := (date shr 9);
  if (yy < 40) then begin
    yy := yy + 2000;
  end
  else begin
    yy := yy + 1900;
  end;
  time := Adate.time[0] + 256 * Adate.time[1];
  if time = 0 then begin
    Result := Format('%.4d-%.2d-%.2d', [yy, mo, dd]);
  end
  else begin
    hh := time shr 8;
    mm := time and $FF;
    Result := Format('%.4d-%.2d-%.2d %.2d:%.2d', [yy, mo, dd, hh, mm]);
  end;
end;

function GetName(Itm: PProDosItem): string;
var
  Len: integer;
begin
  with Itm^ do begin
    Len := KndLen and $0F;
    SetLength(Result, Len);
    Move(Name, Result[1], Len);
  end;
end;

procedure SetName(Itm: PProDosItem; aName: string);
var
  Len: integer;
begin
  Len := length(aName);
  if Len > 15 then begin
    Len := 15;
  end;
  with Itm^ do begin
    KndLen := (KndLen and $F0) or Len;
    FillChar(Name, SizeOf(Name), ' ');
    Move(aName[1], Name, Len);
  end;
end;

function Ext2Knd(Ext: string): uint8;
var
  i: integer;
begin
  Result := $06; (* dafault Binary *)
  if Ext <> '' then begin
    if Ext[1] = '.' then begin
      Delete(Ext, 1, 1);
    end;
    for i := 1 to length(Ext) do begin
      Ext[i] := UpCase(Ext[i]);
    end;
    for i := 0 to 255 do begin
      if ProDosExt[i] = Ext then begin
        Result := i;
        break;
      end;
    end;
  end;
end;

function Knd2Ext(Kind: uint8): string;
begin
  Result := ProDosExt[Kind];
end;

function MsDosName(Itm: PProDosFileItem; const ADir: string): string;
var
  tmp, Base, Prefix: string;
  ps: integer;
  Len, Num: integer;
begin
  Prefix := IncludeTrailingPathDelimiter(ADir);
  with Itm^ do begin
    Len := KndLen and $0F;
    SetLength(Result, Len);
    Move(FileName, Result[1], Len);
    for ps := 1 to Length(Result) do begin
      if Result[ps] = '.' then begin
        Delete(Result, ps, 1);
      end;
    end;
    if Length(Result) > 8 then begin
      SetLength(Result, 8);
    end;
    Base := Result;
    tmp := Base + '.' + Knd2Ext(Itm^.Kind);
    if FileExists(Prefix + tmp) then begin
      if Length(Base) > 7 then begin
        SetLength(Base, 7);
      end;
      Num := 0;
      repeat
        Inc(Num);
        tmp := Base + IntToStr(Num) + '.' + Knd2Ext(Kind);
      until not FileExists(Prefix + tmp);
    end;
  end;
  Result := tmp;
end;

function ValidName(const aName: string): boolean;
var
  i: integer;
begin
  Result := (Length(aName) >= 1) and (Length(aName) <= 15);
  if not Result then begin
    exit;
  end;
  Result := UpCase(aName[1]) in ['A'..'Z'];
  if not Result then begin
    exit;
  end;
  for i := 2 to Length(aName) do begin
    if not (UpCase(aName[i]) in ['A'..'Z', '0'..'9', '.']) then begin
      Result := False;
      exit;
    end;
  end;
end;

procedure DumpDirBlock(const blk: TBlock);
var
  Dir: PDirBlock;
  i: integer;
begin
  Dir := @blk;
  for i := 1 to 13 do begin
    with dir^.items[i].FileItem do begin
      Writeln(FileName, ' ', KndLen, ' ', FormatProdosDate(CreaDate));
    end;
  end;
end;

end.
