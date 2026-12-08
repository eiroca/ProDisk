unit FMain;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, Menus,
  FAboutGPL, ProDosFS;

type

  { TfmMain }

  TfmMain = class(TForm)
    Exit1: TMenuItem;
    File1: TMenuItem;
    miAbout: TMenuItem;
    mMain: TMainMenu;
    N1: TMenuItem;
    N2: TMenuItem;
    procedure Exit1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure miAboutClick(Sender: TObject);
  private
    Disk: TProDosVolume;


  public

  end;

var
  fmMain: TfmMain;

implementation

{$R *.lfm}

{ TfmMain }

procedure TfmMain.Exit1Click(Sender: TObject);
begin
  Close;
end;

procedure TfmMain.FormCreate(Sender: TObject);
begin
  Caption := Application.Title;
  Disk:= TProDosVolume.Create;
end;

procedure TfmMain.miAboutClick(Sender: TObject);
begin
  AboutGPL(Application.Title);
end;

end.
