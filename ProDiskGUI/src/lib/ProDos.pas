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
  RootDirBlock = 2;
  RootDirSize = 4;
  VBMBlock = 6;

type

  PProDosDate = ^TProDosDate;

  TProDosDate = packed record
    date: uint16;
    time: uint16;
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

  PProDosMultiItem = ^TProDosMultiItem;
  TProDosMultiItem = packed record
    case integer of
      0: (info: TProDosItem);
      1: (asFile: TProDosFileItem);
      $F: (asVolume: TProDosVolItem);
      $E: (asDir: TProDosDirItem);
  end;

  PDirBlock = ^TDirBlock;

  TDirBlock = packed record
    prvBlk: uint16;
    nxtBlk: uint16;
    items: array[1..13] of TProDosMultiItem;
    filler: uint8;
  end;

  PBlock = ^TBlock;
  TBlock = record
    case integer of
      0: (raw: array[0..BlockSize - 1] of uint8);
      1: (asDir: TDirBlock);
  end;

  TProDosFileType = record
    ID: string[3];
    Ext: string[3];
    Description: string[64];
    Mode: string[16];
  end;

  TProDosTypeTable = array[0..255] of TProDosFileType;

  TProDosPlatform = (ppAll, ppAppleII, ppAppleIII, ppAppleIIgs);
  TProDosTypeFormat = (tfExt, tfHex);

var
  ProDosPlatform: TProDosPlatform = ppAll;
  ProDosTypeDisplay: TProDosTypeFormat = tfExt;
  ProDosTypeExport: TProDosTypeFormat = tfExt;

const
  af_Delete = 128;
  af_Rename = 64;
  af_Modify = 32;
  af_Write = 2;
  af_Read = 1;

const
  (*
     Resolution order:
     Apple II -> Core,
     Apple /// -> Core,
     Apple IIgs -> Apple II -> Core,
     All -> Apple IIgs -> Apple II -> Apple /// -> Core.
  *)
  (* Common ProDOS file types, present on every platform. *)
  ProDosExtCore: TProDosTypeTable = (
    (ID: '$00'; Ext: '$$$'; Description: 'Typeless file'; Mode: 'ProDOS'),
    (ID: '$01'; Ext: 'BAD'; Description: 'Bad block file'; Mode: 'ProDOS'),
    (ID: '$02'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$03'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$04'; Ext: 'TXT'; Description: 'ASCII text file'; Mode: 'ProDOS'),
    (ID: '$05'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$06'; Ext: 'BIN'; Description: 'General binary file'; Mode: 'ProDOS'),
    (ID: '$07'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$08'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$09'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0F'; Ext: 'DIR'; Description: 'Directory file'; Mode: 'ProDOS'),
    (ID: '$10'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$11'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$12'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$13'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$14'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$15'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$16'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$17'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$18'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$19'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$20'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$21'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$22'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$23'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$24'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$25'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$26'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$27'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$28'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$29'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$30'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$31'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$32'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$33'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$34'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$35'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$36'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$37'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$38'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$39'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$40'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$41'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$42'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$43'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$44'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$45'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$46'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$47'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$48'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$49'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$50'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$51'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$52'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$53'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$54'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$55'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$56'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$57'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$58'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$59'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$60'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$61'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$62'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$63'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$64'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$65'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$66'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$67'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$68'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$69'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$70'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$71'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$72'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$73'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$74'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$75'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$76'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$77'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$78'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$79'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$80'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$81'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$82'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$83'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$84'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$85'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$86'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$87'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$88'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$89'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$90'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$91'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$92'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$93'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$94'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$95'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$96'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$97'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$98'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$99'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$ED'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F0'; Ext: 'CMD'; Description: 'ProDOS command file'; Mode: 'ProDOS'),
    (ID: '$F1'; Ext: 'OVL'; Description: 'User-defined file 1'; Mode: 'ProDOS'),
    (ID: '$F2'; Ext: 'UD2'; Description: 'User-defined file 2'; Mode: 'ProDOS'),
    (ID: '$F3'; Ext: 'UD3'; Description: 'User-defined file 3'; Mode: 'ProDOS'),
    (ID: '$F4'; Ext: 'UD4'; Description: 'User-defined file 4'; Mode: 'ProDOS'),
    (ID: '$F5'; Ext: 'BAT'; Description: 'User-defined file 5'; Mode: 'ProDOS'),
    (ID: '$F6'; Ext: 'UD6'; Description: 'User-defined file 6'; Mode: 'ProDOS'),
    (ID: '$F7'; Ext: 'UD7'; Description: 'User-defined file 7'; Mode: 'ProDOS'),
    (ID: '$F8'; Ext: 'PRG'; Description: 'User-defined file 8'; Mode: 'ProDOS'),
    (ID: '$F9'; Ext: 'P16'; Description: 'ProDOS-16 system file'; Mode: 'ProDOS'),
    (ID: '$FA'; Ext: 'INT'; Description: 'Integer BASIC program'; Mode: 'Apple II'),
    (ID: '$FB'; Ext: 'IVR'; Description: 'Integer BASIC variables'; Mode: 'Apple II'),
    (ID: '$FC'; Ext: 'BAS'; Description: 'Applesoft BASIC program'; Mode: 'Apple II'),
    (ID: '$FD'; Ext: 'VAR'; Description: 'Applesoft BASIC variables'; Mode: 'Apple II'),
    (ID: '$FE'; Ext: 'REL'; Description: 'EDASM relocatable code'; Mode: 'Apple II'),
    (ID: '$FF'; Ext: 'SYS'; Description: 'ProDOS-8 system file'; Mode: 'ProDOS'));

  (* Apple II specific file types. *)
  ProDosExtAppleII: TProDosTypeTable = (
    (ID: '$00'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$01'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$02'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$03'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$04'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$05'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$06'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$07'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$08'; Ext: 'FOT'; Description: 'Graphics screen file'; Mode: 'Apple II'),
    (ID: '$09'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$10'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$11'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$12'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$13'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$14'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$15'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$16'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$17'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$18'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$19'; Ext: 'ADB'; Description: 'AppleWorks database'; Mode: 'AppleWorks'),
    (ID: '$1A'; Ext: 'AWP'; Description: 'AppleWorks word processor'; Mode: 'AppleWorks'),
    (ID: '$1B'; Ext: 'ASP'; Description: 'AppleWorks spreadsheet'; Mode: 'AppleWorks'),
    (ID: '$1C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$20'; Ext: 'TDM'; Description: 'Desktop Manager file'; Mode: 'Apple II'),
    (ID: '$21'; Ext: 'IPS'; Description: 'Instant Pascal source'; Mode: 'Apple II'),
    (ID: '$22'; Ext: 'UPV'; Description: 'UCSD Pascal volume'; Mode: 'Apple II'),
    (ID: '$23'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$24'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$25'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$26'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$27'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$28'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$29'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2A'; Ext: '8SC'; Description: 'Source code'; Mode: 'Apple II'),
    (ID: '$2B'; Ext: '8OB'; Description: 'Object code'; Mode: 'Apple II'),
    (ID: '$2C'; Ext: '8IC'; Description: 'Interpreted code'; Mode: 'Apple II'),
    (ID: '$2D'; Ext: '8LD'; Description: 'Language data'; Mode: 'Apple II'),
    (ID: '$2E'; Ext: 'P8C'; Description: 'ProDOS 8 code module'; Mode: 'ProDOS'),
    (ID: '$2F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$30'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$31'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$32'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$33'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$34'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$35'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$36'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$37'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$38'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$39'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$40'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$41'; Ext: 'OCR'; Description: 'Optical character recognition'; Mode: 'Apple II'),
    (ID: '$42'; Ext: 'FTD'; Description: 'File type definitions'; Mode: 'Apple II'),
    (ID: '$43'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$44'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$45'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$46'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$47'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$48'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$49'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$50'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$51'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$52'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$53'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$54'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$55'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$56'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$57'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$58'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$59'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$60'; Ext: 'PRE'; Description: 'PC pre-boot'; Mode: 'PC Transporter'),
    (ID: '$61'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$62'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$63'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$64'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$65'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$66'; Ext: 'NCF'; Description: 'ProDOS File Navigator command file'; Mode: 'ProDOS'),
    (ID: '$67'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$68'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$69'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6B'; Ext: 'BIO'; Description: 'PC BIOS'; Mode: 'PC Transporter'),
    (ID: '$6C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6D'; Ext: 'DVR'; Description: 'PC driver'; Mode: 'PC Transporter'),
    (ID: '$6E'; Ext: 'PRE'; Description: 'PC pre-boot'; Mode: 'PC Transporter'),
    (ID: '$6F'; Ext: 'HDV'; Description: 'PC hard disk image'; Mode: 'PC Transporter'),
    (ID: '$70'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$71'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$72'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$73'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$74'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$75'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$76'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$77'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$78'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$79'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$80'; Ext: 'GES'; Description: 'GEOS system file'; Mode: 'GEOS'),
    (ID: '$81'; Ext: 'GEA'; Description: 'GEOS desk accessory'; Mode: 'GEOS'),
    (ID: '$82'; Ext: 'GEO'; Description: 'GEOS application'; Mode: 'GEOS'),
    (ID: '$83'; Ext: 'GED'; Description: 'GEOS document'; Mode: 'GEOS'),
    (ID: '$84'; Ext: 'GEF'; Description: 'GEOS font'; Mode: 'GEOS'),
    (ID: '$85'; Ext: 'GEP'; Description: 'GEOS printer driver'; Mode: 'GEOS'),
    (ID: '$86'; Ext: 'GEI'; Description: 'GEOS input driver'; Mode: 'GEOS'),
    (ID: '$87'; Ext: 'GEX'; Description: 'GEOS auxiliary driver'; Mode: 'GEOS'),
    (ID: '$88'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$89'; Ext: 'GEV'; Description: 'GEOS swap file'; Mode: 'GEOS'),
    (ID: '$8A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8B'; Ext: 'GEC'; Description: 'GEOS clock driver'; Mode: 'GEOS'),
    (ID: '$8C'; Ext: 'GEK'; Description: 'GEOS interface card driver'; Mode: 'GEOS'),
    (ID: '$8D'; Ext: 'GEW'; Description: 'GEOS formatting data'; Mode: 'GEOS'),
    (ID: '$8E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$90'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$91'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$92'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$93'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$94'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$95'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$96'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$97'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$98'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$99'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DB'; Ext: 'DBM'; Description: 'DB Master document'; Mode: 'Apple II'),
    (ID: '$DC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E0'; Ext: 'SHK'; Description: 'Archive'; Mode: 'Apple II'),
    (ID: '$E1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$ED'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EE'; Ext: 'R16'; Description: 'EDASM 816 relocatable code'; Mode: 'Apple II'),
    (ID: '$EF'; Ext: 'PAS'; Description: 'Pascal area'; Mode: 'Apple II'),
    (ID: '$F0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FF'; Ext: ''; Description: ''; Mode: ''));

  (* Apple /// specific file types. *)
  ProDosExtAppleIII: TProDosTypeTable = (
    (ID: '$00'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$01'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$02'; Ext: 'PCD'; Description: 'Pascal code file'; Mode: 'Apple ///'),
    (ID: '$03'; Ext: 'PTX'; Description: 'Pascal text file'; Mode: 'Apple ///'),
    (ID: '$04'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$05'; Ext: 'PDA'; Description: 'Pascal data file'; Mode: 'Apple ///'),
    (ID: '$06'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$07'; Ext: 'FNT'; Description: 'Font file'; Mode: 'Apple ///'),
    (ID: '$08'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$09'; Ext: 'BA3'; Description: 'Apple III BASIC program'; Mode: 'Apple ///'),
    (ID: '$0A'; Ext: 'DA3'; Description: 'Apple III BASIC data'; Mode: 'Apple ///'),
    (ID: '$0B'; Ext: 'WPF'; Description: 'Word processor file'; Mode: 'Apple ///'),
    (ID: '$0C'; Ext: 'SOS'; Description: 'SOS system file'; Mode: 'Apple ///'),
    (ID: '$0D'; Ext: '$0D'; Description: 'SOS reserved'; Mode: 'Apple ///'),
    (ID: '$0E'; Ext: '$0E'; Description: 'SOS reserved'; Mode: 'Apple ///'),
    (ID: '$0F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$10'; Ext: 'RPD'; Description: 'RPS data file'; Mode: 'Apple ///'),
    (ID: '$11'; Ext: 'RPI'; Description: 'RPS index file'; Mode: 'Apple ///'),
    (ID: '$12'; Ext: 'AFD'; Description: 'AppleFile discard file'; Mode: 'Apple ///'),
    (ID: '$13'; Ext: 'AFM'; Description: 'AppleFile model file'; Mode: 'Apple ///'),
    (ID: '$14'; Ext: 'AFR'; Description: 'AppleFile report format file'; Mode: 'Apple ///'),
    (ID: '$15'; Ext: 'SCL'; Description: 'Screen library file'; Mode: 'Apple ///'),
    (ID: '$16'; Ext: 'PFS'; Description: 'PFS document'; Mode: 'Apple ///'),
    (ID: '$17'; Ext: '$17'; Description: 'SOS reserved'; Mode: 'Apple ///'),
    (ID: '$18'; Ext: '$18'; Description: 'SOS reserved'; Mode: 'Apple ///'),
    (ID: '$19'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$20'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$21'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$22'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$23'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$24'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$25'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$26'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$27'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$28'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$29'; Ext: '3SD'; Description: 'SOS directory'; Mode: 'Apple ///'),
    (ID: '$2A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$30'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$31'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$32'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$33'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$34'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$35'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$36'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$37'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$38'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$39'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$40'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$41'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$42'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$43'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$44'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$45'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$46'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$47'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$48'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$49'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$50'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$51'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$52'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$53'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$54'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$55'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$56'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$57'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$58'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$59'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$5F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$60'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$61'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$62'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$63'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$64'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$65'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$66'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$67'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$68'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$69'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$70'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$71'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$72'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$73'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$74'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$75'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$76'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$77'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$78'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$79'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$80'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$81'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$82'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$83'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$84'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$85'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$86'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$87'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$88'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$89'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$90'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$91'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$92'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$93'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$94'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$95'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$96'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$97'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$98'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$99'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E0'; Ext: 'PAS'; Description: 'Pascal area'; Mode: 'Apple ///'),
    (ID: '$E1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$ED'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EF'; Ext: 'PAR'; Description: 'Pascal area'; Mode: 'Apple ///'),
    (ID: '$F0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FF'; Ext: ''; Description: ''; Mode: ''));

  (* Apple IIgs specific file types. *)
  ProDosExtAppleIIgs: TProDosTypeTable = (
    (ID: '$00'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$01'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$02'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$03'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$04'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$05'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$06'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$07'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$08'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$09'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$0F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$10'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$11'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$12'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$13'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$14'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$15'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$16'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$17'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$18'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$19'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$1F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$20'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$21'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$22'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$23'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$24'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$25'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$26'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$27'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$28'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$29'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$2F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$30'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$31'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$32'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$33'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$34'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$35'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$36'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$37'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$38'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$39'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$3F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$40'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$41'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$42'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$43'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$44'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$45'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$46'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$47'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$48'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$49'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$4F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$50'; Ext: 'GWP'; Description: 'Apple IIgs word processing'; Mode: 'Apple IIgs'),
    (ID: '$51'; Ext: 'GSS'; Description: 'Apple IIgs spreadsheet'; Mode: 'Apple IIgs'),
    (ID: '$52'; Ext: 'GDB'; Description: 'Apple IIgs database'; Mode: 'Apple IIgs'),
    (ID: '$53'; Ext: 'DRW'; Description: 'Object-oriented graphics'; Mode: 'Apple IIgs'),
    (ID: '$54'; Ext: 'GDP'; Description: 'Apple IIgs desktop publishing'; Mode: 'Apple IIgs'),
    (ID: '$55'; Ext: 'HMD'; Description: 'HyperMedia'; Mode: 'Apple IIgs'),
    (ID: '$56'; Ext: 'EDU'; Description: 'Educational program data'; Mode: 'Apple IIgs'),
    (ID: '$57'; Ext: 'STN'; Description: 'Stationery'; Mode: 'Apple IIgs'),
    (ID: '$58'; Ext: 'HLP'; Description: 'Help file'; Mode: 'Apple IIgs'),
    (ID: '$59'; Ext: 'COM'; Description: 'Communications'; Mode: 'Apple IIgs'),
    (ID: '$5A'; Ext: 'CFG'; Description: 'Configuration'; Mode: 'Apple IIgs'),
    (ID: '$5B'; Ext: 'ANM'; Description: 'Animation'; Mode: 'Apple IIgs'),
    (ID: '$5C'; Ext: 'MUM'; Description: 'Multimedia'; Mode: 'Apple IIgs'),
    (ID: '$5D'; Ext: 'ENT'; Description: 'Entertainment'; Mode: 'Apple IIgs'),
    (ID: '$5E'; Ext: 'DVU'; Description: 'Development utility'; Mode: 'Apple IIgs'),
    (ID: '$5F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$60'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$61'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$62'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$63'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$64'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$65'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$66'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$67'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$68'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$69'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$6F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$70'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$71'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$72'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$73'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$74'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$75'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$76'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$77'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$78'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$79'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$7F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$80'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$81'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$82'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$83'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$84'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$85'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$86'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$87'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$88'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$89'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$8F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$90'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$91'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$92'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$93'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$94'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$95'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$96'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$97'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$98'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$99'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9A'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9B'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9C'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9D'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9E'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$9F'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A0'; Ext: 'WP'; Description: 'WordPerfect document'; Mode: 'Apple IIgs'),
    (ID: '$A1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$A9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AB'; Ext: 'GSB'; Description: 'Apple IIgs BASIC program'; Mode: 'Apple IIgs'),
    (ID: '$AC'; Ext: 'TDF'; Description: 'Apple IIgs BASIC TDF'; Mode: 'Apple IIgs'),
    (ID: '$AD'; Ext: 'BDF'; Description: 'Apple IIgs BASIC data'; Mode: 'Apple IIgs'),
    (ID: '$AE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$AF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$B0'; Ext: 'SRC'; Description: 'Apple IIgs source code'; Mode: 'Apple IIgs'),
    (ID: '$B1'; Ext: 'OBJ'; Description: 'Apple IIgs object code'; Mode: 'Apple IIgs'),
    (ID: '$B2'; Ext: 'LIB'; Description: 'Apple IIgs library'; Mode: 'Apple IIgs'),
    (ID: '$B3'; Ext: 'S16'; Description: 'Apple IIgs application program'; Mode: 'Apple IIgs'),
    (ID: '$B4'; Ext: 'RTL'; Description: 'Apple IIgs runtime library'; Mode: 'Apple IIgs'),
    (ID: '$B5'; Ext: 'EXE'; Description: 'Apple IIgs shell script'; Mode: 'Apple IIgs'),
    (ID: '$B6'; Ext: 'PIF'; Description: 'Apple IIgs permanent INIT'; Mode: 'Apple IIgs'),
    (ID: '$B7'; Ext: 'TIF'; Description: 'Apple IIgs temporary INIT'; Mode: 'Apple IIgs'),
    (ID: '$B8'; Ext: 'NDA'; Description: 'Apple IIgs new desk accessory'; Mode: 'Apple IIgs'),
    (ID: '$B9'; Ext: 'CDA'; Description: 'Apple IIgs classic desk accessory'; Mode: 'Apple IIgs'),
    (ID: '$BA'; Ext: 'TOL'; Description: 'Apple IIgs tool'; Mode: 'Apple IIgs'),
    (ID: '$BB'; Ext: 'DRV'; Description: 'Apple IIgs device driver'; Mode: 'Apple IIgs'),
    (ID: '$BC'; Ext: 'LDF'; Description: 'Apple IIgs generic load file'; Mode: 'Apple IIgs'),
    (ID: '$BD'; Ext: 'FST'; Description: 'Apple IIgs file system translator'; Mode: 'Apple IIgs'),
    (ID: '$BE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$BF'; Ext: 'DOC'; Description: 'Apple IIgs document'; Mode: 'Apple IIgs'),
    (ID: '$C0'; Ext: 'PNT'; Description: 'Apple IIgs packed Super HiRes'; Mode: 'Apple IIgs'),
    (ID: '$C1'; Ext: 'PIC'; Description: 'Apple IIgs Super HiRes'; Mode: 'Apple IIgs'),
    (ID: '$C2'; Ext: 'ANI'; Description: 'PaintWorks animation'; Mode: 'Apple IIgs'),
    (ID: '$C3'; Ext: 'PAL'; Description: 'PaintWorks palette'; Mode: 'Apple IIgs'),
    (ID: '$C4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$C5'; Ext: 'OOG'; Description: 'Object-oriented graphics'; Mode: 'Apple IIgs'),
    (ID: '$C6'; Ext: 'SCR'; Description: 'Script'; Mode: 'Apple IIgs'),
    (ID: '$C7'; Ext: 'CDV'; Description: 'Apple IIgs control panel'; Mode: 'Apple IIgs'),
    (ID: '$C8'; Ext: 'FON'; Description: 'Apple IIgs font'; Mode: 'Apple IIgs'),
    (ID: '$C9'; Ext: 'FND'; Description: 'Apple IIgs Finder data'; Mode: 'Apple IIgs'),
    (ID: '$CA'; Ext: 'ICN'; Description: 'Apple IIgs icon file'; Mode: 'Apple IIgs'),
    (ID: '$CB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$CF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$D5'; Ext: 'MUS'; Description: 'Music'; Mode: 'Apple IIgs'),
    (ID: '$D6'; Ext: 'INS'; Description: 'Instrument'; Mode: 'Apple IIgs'),
    (ID: '$D7'; Ext: 'MDI'; Description: 'MIDI'; Mode: 'Apple IIgs'),
    (ID: '$D8'; Ext: 'SND'; Description: 'Apple IIgs audio'; Mode: 'Apple IIgs'),
    (ID: '$D9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$DF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E2'; Ext: 'ATK'; Description: 'AppleTalk data'; Mode: 'Apple IIgs'),
    (ID: '$E3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$E9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$ED'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$EF'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F0'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F1'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F2'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F3'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F4'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F5'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F6'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F7'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F8'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$F9'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FA'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FB'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FC'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FD'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FE'; Ext: ''; Description: ''; Mode: ''),
    (ID: '$FF'; Ext: ''; Description: ''; Mode: ''));

function GetName(Itm: PProDosItem): string;
procedure SetName(Itm: PProDosItem; aName: string);

function Ext2Knd(Ext: string): uint8;
function ProDosTypeInfo(Kind: uint8): TProDosFileType;
function Knd2Ext(Kind: uint8): string;
function Knd2TypeText(Kind: uint8): string;
function Knd2FileExt(Kind: uint8): string;
function Knd2Description(Kind: uint8): string;
function Knd2Mode(Kind: uint8): string;

function LocalName(Itm: PProDosFileItem; const ADir: string = ''): string;

function ConvertDate(d: double): TProDosDate;
function ProDosFileSizeOf(Itm: PProDosFileItem): longint;
function FormatProDosDate(const ADate: TProDosDate): string;

function ValidName(const aName: string): boolean;

procedure DumpDirBlock(const blk: TBlock);

implementation

uses
  SysUtils;

function ProDosFileSizeOf(Itm: PProDosFileItem): longint;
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
  Result.date := date;
  Result.time := time;
end;

function FormatProDosDate(const ADate: TProDosDate): string;
var
  date: word;
  time: word;
  yy, mo, dd, hh, mm: word;
begin
  date := ADate.date;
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
  time := Adate.time;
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
  Result := '';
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

function HexTypeCode(Kind: uint8): string; inline;
begin
  Result := Format('$%.2X', [Kind]);
end;

function ProDosTypeInfo(Kind: uint8): TProDosFileType;
begin
  case ProDosPlatform of
    ppAppleII: begin
      Result := ProDosExtAppleII[Kind];
    end;
    ppAppleIII: begin
      Result := ProDosExtAppleIII[Kind];
    end;
    ppAppleIIgs: begin
      Result := ProDosExtAppleIIgs[Kind];
      if Result.Ext = '' then begin
        Result := ProDosExtAppleII[Kind];
      end;
    end;
    else begin
      Result := ProDosExtAppleIIgs[Kind];
      if Result.Ext = '' then begin
        Result := ProDosExtAppleII[Kind];
        if Result.Ext = '' then begin
          Result := ProDosExtAppleIII[Kind];
        end;
      end;
    end;
  end;
  if Result.Ext = '' then begin
    Result := ProDosExtCore[Kind];
    if Result.Ext = '' then begin
      Result.ID := HexTypeCode(Kind);
      Result.Ext := HexTypeCode(Kind);
      Result.Description := 'Reserved';
      Result.Mode := 'Unknown';
    end;
  end;
end;

function FindExtInTable(const Table: TProDosTypeTable; const Ext: string; out Kind: uint8): boolean;
var
  i: integer;
begin
  Result := False;
  for i := 0 to 255 do begin
    if Table[i].Ext = Ext then begin
      Kind := i;
      Result := True;
      exit;
    end;
  end;
end;

function Ext2Knd(Ext: string): uint8;
var
  Code: integer;
  Found: boolean;
  Kind: uint8;
begin
  Result := $06; (* default Binary *)
  if Ext = '' then begin
    exit;
  end;
  if Ext[1] = '.' then begin
    Delete(Ext, 1, 1);
  end;
  Ext := UpperCase(Ext);
  if (Ext <> '') and (Ext[1] = '$') and TryStrToInt(Ext, Code) and (Code >= 0) and (Code <= 255) then begin
    Result := Code;
    exit;
  end;
  Found := False;
  case ProDosPlatform of
    ppAppleII: begin
      Found := FindExtInTable(ProDosExtAppleII, Ext, Kind);
    end;
    ppAppleIII: begin
      Found := FindExtInTable(ProDosExtAppleIII, Ext, Kind);
    end;
    ppAppleIIgs: begin
      Found := FindExtInTable(ProDosExtAppleIIgs, Ext, Kind);
      if not Found then begin
        Found := FindExtInTable(ProDosExtAppleII, Ext, Kind);
      end;
    end;
    else begin
      Found := FindExtInTable(ProDosExtAppleIIgs, Ext, Kind);
      if not Found then begin
        Found := FindExtInTable(ProDosExtAppleII, Ext, Kind);
      end;
      if not Found then begin
        Found := FindExtInTable(ProDosExtAppleIII, Ext, Kind);
      end;
    end;
  end;
  if not Found then begin
    Found := FindExtInTable(ProDosExtCore, Ext, Kind);
  end;
  if Found then begin
    Result := Kind;
  end;
end;

function Knd2Ext(Kind: uint8): string;
begin
  Result := ProDosTypeInfo(Kind).Ext;
end;

function Knd2TypeText(Kind: uint8): string;
begin
  if ProDosTypeDisplay = tfHex then begin
    Result := HexTypeCode(Kind);
  end
  else begin
    Result := Knd2Ext(Kind);
  end;
end;

function Knd2FileExt(Kind: uint8): string;
begin
  if ProDosTypeExport = tfHex then begin
    Result := HexTypeCode(Kind);
  end
  else begin
    Result := Knd2Ext(Kind);
  end;
end;

function Knd2Description(Kind: uint8): string;
begin
  Result := ProDosTypeInfo(Kind).Description;
end;

function Knd2Mode(Kind: uint8): string;
begin
  Result := ProDosTypeInfo(Kind).Mode;
end;

function LocalName(Itm: PProDosFileItem; const ADir: string): string;
var
  tmp, ext, Base, Stem, Prefix: string;
  Len, Num: integer;
  HasExt: boolean;
begin
  Result := '';
  Prefix := IncludeTrailingPathDelimiter(ADir);
  with Itm^ do begin
    Len := KndLen and $0F;
    SetLength(Result, Len);
    Move(FileName, Result[1], Len);
    Base := Result;
    ext := '.' + Knd2FileExt(Itm^.Kind);
    Stem := Base;
    HasExt := (Length(Base) >= Length(ext)) and SameText(Copy(Base, Length(Base) - Length(ext) + 1, Length(ext)), ext);
    if HasExt then begin
      Stem := Copy(Base, 1, Length(Base) - Length(ext));
      tmp := Base;
    end
    else begin
      tmp := Base + ext;
    end;
    Num := 0;
    while FileExists(Prefix + tmp) do begin
      Inc(Num);
      tmp := Stem + IntToStr(Num) + ext;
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
    with dir^.items[i].asFile do begin
      Writeln(FileName, ' ', KndLen, ' ', FormatProDosDate(CreaDate));
    end;
  end;
end;

end.
