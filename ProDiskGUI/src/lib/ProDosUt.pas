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
unit ProDosUt;

{$MODE Delphi}

interface

uses
  ProDos, ProDosFS;

type
  TNameStr = string[15];
  TExtStr = string[3];

procedure PrintVolItem(Item: PProDosVolItem; Ext: boolean);
procedure PrintSubItem(Item: PProDosDirItem; Ext: boolean);
procedure PrintFileItem(Item: PProDosFileItem; Ext: boolean);
procedure PrintSubFileItem(Item: PProDosFileItem; Ext: boolean);

implementation

uses
  SysUtils;

const
  HexStr: array[0..15] of char = '0123456789ABCDEF';


(* General printing/coversion functions *)
function Print2(a: word): string;
begin
  if a < 10 then begin
    Write('0', a);
  end
  else begin
    Write(a);
  end;
  Print2 := '';
end;

function PrintHex4(wr: word): string;
var
  tmp: string;
begin
  tmp := HexStr[(wr shr 12) and $F] + HexStr[(wr shr 8) and $F] + HexStr[(wr shr 4) and $F] + HexStr[(wr) and $F];
  PrintHex4 := tmp;
end;

function PrintAccess(Access: byte): string;
begin
  if (Access and af_Delete) <> 0 then begin
    Write('+d');
  end
  else begin
    Write('-d');
  end;
  if (Access and af_Rename) <> 0 then begin
    Write('+n');
  end
  else begin
    Write('-n');
  end;
  if (Access and af_Modify) <> 0 then begin
    Write('+a');
  end
  else begin
    Write('-a');
  end;
  if (Access and af_Write) <> 0 then begin
    Write('+w');
  end
  else begin
    Write('-w');
  end;
  if (Access and af_Read) <> 0 then begin
    Write('+r');
  end
  else begin
    Write('-r');
  end;
  PrintAccess := '';
end;

function PrintDate(ADate: TProDosDate): string;
var
  date, time, yy, mo, dd, hh, mm: word;
begin
  date := ADate.date;
  time := Adate.time;
  if (date = 0) then begin
    Result := '';
    exit;
  end;
  if (date = 0) and (time = 0) then begin
    Write('<NO DATE>');
  end
  else begin
    dd := date and $1F;
    mo := (date shr 5) and $0F;
    date := (date shr 9);
    if (date < 40) then begin
      yy := date + 2000;
    end
    else begin
      yy := date + 1900;
    end;
    hh := time shr 8;
    mm := time and $FF;
    Write(Print2(dd), '-', Print2(mo), '-', yy, ' ');
    Write(Print2(hh), ':', Print2(mm), ' ');
  end;
  PrintDate := '';
end;

function PrintKnd(Knd: byte): string;
var
  tmp: string;
begin
  if Knd > 10 then begin
    tmp := '$0' + Chr(55 + Knd);
  end
  else begin
    tmp := '$0' + Chr(Knd + 48);
  end;
  case Knd of
    0: begin
      tmp := tmp + ' deleted file';
    end;
    1: begin
      tmp := tmp + ' 1 block file';
    end;
    2: begin
      tmp := tmp + ' <128K file';
    end;
    3: begin
      tmp := tmp + ' big file';
    end;
    $D: begin
      tmp := tmp + ' subdirectory file';
    end;
    $E: begin
      tmp := tmp + ' subdirectory header';
    end;
    $F: begin
      tmp := tmp + ' volume header';
    end;
    else begin
      tmp := tmp + ' unknown';
    end;
  end;
  PrintKnd := tmp;
end;

procedure PrintVolItem(Item: PProDosVolItem; Ext: boolean);
var
  Name: TNameStr;
begin
  with Item^ do begin
    Name := GetName(PProDosItem(Item));
    if Ext then begin
      Writeln('Kind         : ', PrintKnd((KndLen and $F0) shr 4));
      Writeln('FileName Len : ', (KndLen and $0F));
      Writeln('FileName     : ', Name);
      Writeln('Creation Date: ', PrintDate(CreaDate));
      Writeln('Prodos Vers. : ', VerPro);
      Writeln('Min Prodos   : ', MinPro);
      Writeln('Access flag  : ', PrintAccess(Access));
      Writeln('Item length  : ', ItmLen);
      Writeln('Item in block: ', ItmInBlk);
      Writeln('Num of items : ', NumItem);
      Writeln('VBM position : ', VBMBlk);
      Writeln('Num of Blocks: ', TotalBlk);
    end
    else begin
      Writeln('/', Name, ' Access:', PrintAccess(Access));
    end;
  end;
end;

procedure PrintSubItem(Item: PProDosDirItem; Ext: boolean);
var
  Name: TNameStr;
begin
  with Item^ do begin
    Name := GetName(PProDosItem(Item));
    if Ext then begin
      Writeln('Kind         : ', PrintKnd((KndLen and $F0) shr 4));
      Writeln('FileName Len : ', (KndLen and $0F));
      Writeln('FileName     : ', Name);
      Writeln('Creation Date: ', PrintDate(CreaDate));
      Writeln('Prodos Vers. : ', VerPro);
      Writeln('Min Prodos   : ', MinPro);
      Writeln('Access flag  : ', PrintAccess(Access));
      Writeln('Item length  : ', ItmLen);
      Writeln('Item in block: ', ItmInBlk);
      Writeln('Num of items : ', NumItem);
      Writeln('Parent Pos.  : ', PrntPos);
      Writeln('Prnt Itm Size: ', PrntItSz);
    end
    else begin
      Writeln('../', Name, ' Access:', PrintAccess(Access));
    end;
  end;
end;

procedure PrintFileItem(Item: PProDosFileItem; Ext: boolean);
var
  Name: TNameStr;
  Siz: longint;
begin
  with Item^ do begin
    Name := GetName(PProDosItem(Item));
    Siz := (longint(Size[2]) * 256 + Size[1]) * 256 + Size[0];
    if Ext then begin
      Writeln('Kind         : ', PrintKnd((KndLen and $F0) shr 4));
      Writeln('FileName Len : ', (KndLen and $0F));
      Writeln('FileName     : ', Name);
      Writeln('File Kind    : ', Knd2Ext(Kind));
      Writeln('File Pos     : ', PosBlk);
      Writeln('Blocks Size  : ', SizBlk);
      Writeln('Size         : ', Siz);
      Writeln('Creation Date: ', PrintDate(CreaDate));
      Writeln('Modifify Date: ', PrintDate(ModiDate));
      Writeln('Prodos Vers. : ', VerPro);
      Writeln('Min Prodos   : ', MinPro);
      Writeln('Access flag  : ', PrintAccess(Access));
      Writeln('Aux. Bits    : $', PrintHex4(AuxBit));
      Writeln('Num. Block   : ', NumBlk);
    end
    else begin
      if (KndLen and $F0) = 0 then begin
        exit;
      end;
      if (Access and 2) = 0 then begin
        Write('*');
      end
      else begin
        Write(' ');
      end;
      Writeln(Name, ' ', Knd2Ext(Kind), SizBlk: 5, ' ', PrintDate(ModiDate), ' ',
        PrintDate(CreaDate), ' ', Siz: 8, ' $', PrintHex4(AuxBit));
    end;
  end;
end;

procedure PrintSubFileItem(Item: PProDosFileItem; Ext: boolean);
var
  Name: TNameStr;
  Siz: longint;
begin
  with Item^ do begin
    Name := GetName(PProDosItem(Item));
    Siz := (longint(Size[2]) * 256 + Size[1]) * 256 + Size[0];
    if Ext then begin
      Writeln('Kind         : ', PrintKnd((KndLen and $F0) shr 4));
      Writeln('FileName Len : ', (KndLen and $0F));
      Writeln('FileName     : ', Name);
      Writeln('File Kind    : ', Knd2Ext(Kind));
      Writeln('File Pos     : ', PosBlk);
      Writeln('Blocks Size  : ', SizBlk);
      Writeln('Size         : ', Siz);
      Writeln('Creation Date: ', PrintDate(CreaDate));
      Writeln('Modifify Date: ', PrintDate(ModiDate));
      Writeln('Prodos Vers. : ', VerPro);
      Writeln('Min Prodos   : ', MinPro);
      Writeln('Access flag  : ', PrintAccess(Access));
      Writeln('Aux. Bits    : $', PrintHex4(AuxBit));
      Writeln('Num. Block   : ', NumBlk);
    end
    else begin
      if (KndLen and $F0) = 0 then begin
        exit;
      end;
      if (Access and 2) = 0 then begin
        Write('*');
      end
      else begin
        Write(' ');
      end;
      Writeln(Name, ' ', Knd2Ext(Kind), SizBlk: 5, ' ', PrintDate(ModiDate), ' ',
        PrintDate(CreaDate), PrintAccess(Access));
    end;
  end;
end;

procedure PrintDir(Dir: TProDosDirectory; Ext: boolean);
var
  Buf: TBlock;
  Lnk: PProDosChain;
  Itm: pointer;
  Pos: word;
  i: word;
begin
  Pos := 4;
  with Dir, TProDosVolume(Dir.Volume) do begin
    Lnk := @Buf;
    ReadBlock(DirBlk, Buf);
    i := 0;
    while i < Info.NumItem do begin
      if Pos + Info.ItmLen > BlockSize then begin
        if Lnk^.NxtBlk = 0 then begin
          break;
        end;
        Pos := 4;
        ReadBlock(Lnk^.NxtBlk, Buf);
      end;
      Itm := @Buf.raw[Pos];
      case (PProDosItem(Itm)^.KndLen and $F0) shr 4 of
        $0F: begin
          PrintVolItem(Itm, Ext);
        end;
        $0E: begin
          PrintSubItem(Itm, Ext);
        end;
        $0D: begin
          PrintSubFileItem(Itm, Ext);
          Inc(i);
        end;
        1..3: begin
          PrintFileItem(Itm, Ext);
          Inc(i);
        end;
        0: begin
          (* empty or deleted entry *)
        end;
        else begin
          Inc(i);
        end;
      end;
      Inc(Pos, Info.ItmLen);
    end;
  end;
end;

end.
