unit FluiToast;

interface

uses
  Winapi.Windows, System.Classes, System.UITypes, Vcl.Graphics,
  FluiToast.Types, FluiToast.View, FluiToast.Manager,
  Vcl.ExtCtrls, Vcl.Imaging.pngimage, Vcl.Imaging.jpeg;

type
  [ComponentPlatformsAttribute(pidWin32 or pidWin64)]
  TFluiToast = class(TComponent, IFluiToast)
  private
    FRefCount: Integer;
    FAutoFree: Boolean;
    FTitle: string;
    FMessage: string;
    FType: TFluiToastType;
    FPosition: TFluiToastPosition;
    FDuration: Integer;
    FOnClick: TFluiToastAction;
    FActionText: string;
    FOnActionClick: TFluiToastAction;
    FRounding: Integer;
    FBackgroundColor: TColor;
    FTitleColor: TColor;
    FMessageColor: TColor;
    FBorderColor: TColor;
    FFontName: string;
    FImage: TPicture;
    FShowIcon: Boolean;
    FShowCloseButton: Boolean;
    FShowProgressBar: Boolean;
    FPauseOnHover: Boolean;
    FCloseOnClick: Boolean;
    FAnimate: Boolean;
    FToastWidth: Integer;
    procedure SetImage(const Value: TPicture);
  protected
    function _AddRef: Integer; stdcall;
    function _Release: Integer; stdcall;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    class function New: IFluiToast;
    class procedure Success(const ATitle, AMessage: string;
      ADuration: Integer = 3500;
      APosition: TFluiToastPosition = ftpBottomRight);
    class procedure Error(const ATitle, AMessage: string;
      ADuration: Integer = 4500;
      APosition: TFluiToastPosition = ftpBottomRight);
    class procedure Warning(const ATitle, AMessage: string;
      ADuration: Integer = 4000;
      APosition: TFluiToastPosition = ftpBottomRight);
    class procedure Info(const ATitle, AMessage: string;
      ADuration: Integer = 3500;
      APosition: TFluiToastPosition = ftpBottomRight);
    class procedure CloseAll;
    class procedure SetMaxVisible(ACount: Integer);

    function Title(const AValue: string): IFluiToast;
    function Message(const AValue: string): IFluiToast;
    function ToastType(const AValue: TFluiToastType): IFluiToast;
    function Position(const AValue: TFluiToastPosition): IFluiToast;
    function Duration(const AValue: Integer): IFluiToast;
    function OnClick(const AValue: TFluiToastAction): IFluiToast;
    function BackgroundColor(const AValue: TColor): IFluiToast;
    function TitleColor(const AValue: TColor): IFluiToast;
    function MessageColor(const AValue: TColor): IFluiToast;
    function BorderColor(const AValue: TColor): IFluiToast;
    function FontName(const AValue: string): IFluiToast;
    function Rounding(const AValue: Integer): IFluiToast;
    function Image(const AValue: TImage): IFluiToast; overload;
    function Image(const AValue: TPicture): IFluiToast; overload;
    function ShowIcon(const AValue: Boolean): IFluiToast;
    function ShowCloseButton(const AValue: Boolean): IFluiToast;
    function ShowProgressBar(const AValue: Boolean): IFluiToast;
    function PauseOnHover(const AValue: Boolean): IFluiToast;
    function CloseOnClick(const AValue: Boolean): IFluiToast;
    function Animate(const AValue: Boolean): IFluiToast;
    function ToastWidth(const AValue: Integer): IFluiToast;
    function ActionButton(const ACaption: string;
      const ACallback: TFluiToastAction): IFluiToast;
    function Clone: IFluiToast;
    procedure Show;
  published
    property DefaultTitle: string read FTitle write FTitle;
    property DefaultMessage: string read FMessage write FMessage;
    property DefaultType: TFluiToastType read FType write FType default ftCustom;
    property DefaultPosition: TFluiToastPosition read FPosition write FPosition default ftpBottomRight;
    property DefaultDuration: Integer read FDuration write FDuration default 3000;
    property DefaultRounding: Integer read FRounding write FRounding default 14;
    property DefaultBackgroundColor: TColor read FBackgroundColor write FBackgroundColor default clWhite;
    property DefaultTitleColor: TColor read FTitleColor write FTitleColor default COLOR_TEXT_TITLE;
    property DefaultMessageColor: TColor read FMessageColor write FMessageColor default COLOR_TEXT_MESSAGE;
    property DefaultBorderColor: TColor read FBorderColor write FBorderColor default COLOR_BORDER_DEFAULT;
    property DefaultFontName: string read FFontName write FFontName;
    property DefaultImage: TPicture read FImage write SetImage;
    property DefaultShowIcon: Boolean read FShowIcon write FShowIcon default True;
    property DefaultShowCloseButton: Boolean read FShowCloseButton write FShowCloseButton default True;
    property DefaultShowProgressBar: Boolean read FShowProgressBar write FShowProgressBar default True;
    property DefaultPauseOnHover: Boolean read FPauseOnHover write FPauseOnHover default True;
    property DefaultCloseOnClick: Boolean read FCloseOnClick write FCloseOnClick default True;
    property DefaultAnimate: Boolean read FAnimate write FAnimate default True;
    property DefaultWidth: Integer read FToastWidth write FToastWidth default 360;
  end;

implementation

{ TFluiToast }

constructor TFluiToast.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FRefCount := 0;
  FAutoFree := False;
  FType := ftCustom;
  FPosition := ftpBottomRight;
  FDuration := 3000;
  FRounding := 14;
  FBackgroundColor := clWhite;
  FTitleColor := COLOR_TEXT_TITLE;
  FMessageColor := COLOR_TEXT_MESSAGE;
  FBorderColor := COLOR_BORDER_DEFAULT;
  FFontName := 'Google Sans';
  FImage := TPicture.Create;
  FShowIcon := True;
  FShowCloseButton := True;
  FShowProgressBar := True;
  FPauseOnHover := True;
  FCloseOnClick := True;
  FAnimate := True;
  FToastWidth := 360;
end;

destructor TFluiToast.Destroy;
begin
  FImage.Free;
  inherited Destroy;
end;

function TFluiToast._AddRef: Integer;
begin
  if FAutoFree then
    Result := InterlockedIncrement(FRefCount)
  else
    Result := -1;
end;

function TFluiToast._Release: Integer;
begin
  if FAutoFree then
  begin
    Result := InterlockedDecrement(FRefCount);
    if Result = 0 then
      Destroy;
  end
  else
    Result := -1;
end;

procedure TFluiToast.SetImage(const Value: TPicture);
begin
  FImage.Assign(Value);
end;

class function TFluiToast.New: IFluiToast;
var
  LObj: TFluiToast;
begin
  LObj := TFluiToast.Create(nil);
  LObj.FAutoFree := True;
  Result := LObj;
end;

class procedure TFluiToast.Success(const ATitle, AMessage: string;
  ADuration: Integer; APosition: TFluiToastPosition);
begin
  New.Title(ATitle).Message(AMessage).ToastType(ftSuccess)
    .Duration(ADuration).Position(APosition).Show;
end;

class procedure TFluiToast.Error(const ATitle, AMessage: string;
  ADuration: Integer; APosition: TFluiToastPosition);
begin
  New.Title(ATitle).Message(AMessage).ToastType(ftError)
    .Duration(ADuration).Position(APosition).Show;
end;

class procedure TFluiToast.Warning(const ATitle, AMessage: string;
  ADuration: Integer; APosition: TFluiToastPosition);
begin
  New.Title(ATitle).Message(AMessage).ToastType(ftWarning)
    .Duration(ADuration).Position(APosition).Show;
end;

class procedure TFluiToast.Info(const ATitle, AMessage: string;
  ADuration: Integer; APosition: TFluiToastPosition);
begin
  New.Title(ATitle).Message(AMessage).ToastType(ftInfo)
    .Duration(ADuration).Position(APosition).Show;
end;

class procedure TFluiToast.CloseAll;
begin
  TFluiToastManager.GetInstance.CloseAll;
end;

class procedure TFluiToast.SetMaxVisible(ACount: Integer);
begin
  TFluiToastManager.GetInstance.MaxVisible := ACount;
end;

function TFluiToast.ActionButton(const ACaption: string;
  const ACallback: TFluiToastAction): IFluiToast;
begin
  FActionText := ACaption;
  FOnActionClick := ACallback;
  Result := Self;
end;

function TFluiToast.Animate(const AValue: Boolean): IFluiToast;
begin
  FAnimate := AValue;
  Result := Self;
end;

function TFluiToast.BackgroundColor(const AValue: TColor): IFluiToast;
begin
  FBackgroundColor := AValue;
  FType := ftCustom;
  Result := Self;
end;

function TFluiToast.BorderColor(const AValue: TColor): IFluiToast;
begin
  FBorderColor := AValue;
  FType := ftCustom;
  Result := Self;
end;

function TFluiToast.CloseOnClick(const AValue: Boolean): IFluiToast;
begin
  FCloseOnClick := AValue;
  Result := Self;
end;

function TFluiToast.Duration(const AValue: Integer): IFluiToast;
begin
  FDuration := AValue;
  Result := Self;
end;

function TFluiToast.FontName(const AValue: string): IFluiToast;
begin
  FFontName := AValue;
  Result := Self;
end;

function TFluiToast.Image(const AValue: TImage): IFluiToast;
begin
  if Assigned(AValue) then
    FImage.Assign(AValue.Picture)
  else
    FImage.Assign(nil);
  Result := Self;
end;

function TFluiToast.Image(const AValue: TPicture): IFluiToast;
begin
  if Assigned(AValue) then
    FImage.Assign(AValue)
  else
    FImage.Assign(nil);
  Result := Self;
end;

function TFluiToast.Message(const AValue: string): IFluiToast;
begin
  FMessage := AValue;
  Result := Self;
end;

function TFluiToast.MessageColor(const AValue: TColor): IFluiToast;
begin
  FMessageColor := AValue;
  FType := ftCustom;
  Result := Self;
end;

function TFluiToast.Clone: IFluiToast;
var
  LClone: TFluiToast;
begin
  LClone := TFluiToast.Create(nil);
  LClone.FAutoFree := True;
  LClone.FTitle := Self.FTitle;
  LClone.FMessage := Self.FMessage;
  LClone.FType := Self.FType;
  LClone.FPosition := Self.FPosition;
  LClone.FDuration := Self.FDuration;
  LClone.FOnClick := Self.FOnClick;
  LClone.FActionText := Self.FActionText;
  LClone.FOnActionClick := Self.FOnActionClick;
  LClone.FRounding := Self.FRounding;
  LClone.FBackgroundColor := Self.FBackgroundColor;
  LClone.FTitleColor := Self.FTitleColor;
  LClone.FMessageColor := Self.FMessageColor;
  LClone.FBorderColor := Self.FBorderColor;
  LClone.FFontName := Self.FFontName;
  LClone.FShowIcon := Self.FShowIcon;
  LClone.FShowCloseButton := Self.FShowCloseButton;
  LClone.FShowProgressBar := Self.FShowProgressBar;
  LClone.FPauseOnHover := Self.FPauseOnHover;
  LClone.FCloseOnClick := Self.FCloseOnClick;
  LClone.FAnimate := Self.FAnimate;
  LClone.FToastWidth := Self.FToastWidth;
  if Assigned(Self.FImage.Graphic) and (not Self.FImage.Graphic.Empty) then
    LClone.FImage.Assign(Self.FImage);
  Result := LClone;
end;

function TFluiToast.OnClick(const AValue: TFluiToastAction): IFluiToast;
begin
  FOnClick := AValue;
  Result := Self;
end;

function TFluiToast.PauseOnHover(const AValue: Boolean): IFluiToast;
begin
  FPauseOnHover := AValue;
  Result := Self;
end;

function TFluiToast.Position(const AValue: TFluiToastPosition): IFluiToast;
begin
  FPosition := AValue;
  Result := Self;
end;

function TFluiToast.Rounding(const AValue: Integer): IFluiToast;
begin
  FRounding := AValue;
  Result := Self;
end;

function TFluiToast.ShowCloseButton(const AValue: Boolean): IFluiToast;
begin
  FShowCloseButton := AValue;
  Result := Self;
end;

function TFluiToast.ShowIcon(const AValue: Boolean): IFluiToast;
begin
  FShowIcon := AValue;
  Result := Self;
end;

function TFluiToast.ShowProgressBar(const AValue: Boolean): IFluiToast;
begin
  FShowProgressBar := AValue;
  Result := Self;
end;

function TFluiToast.ToastWidth(const AValue: Integer): IFluiToast;
begin
  if AValue >= 180 then
    FToastWidth := AValue;
  Result := Self;
end;

procedure TFluiToast.Show;
var
  LView: TFluiToastView;
begin
  LView := TFluiToastView.Create(nil);
  LView.Width := FToastWidth;
  LView.Title := FTitle;
  LView.Message := FMessage;
  LView.ToastType := FType;
  LView.Duration := FDuration;
  LView.OnToastClick := FOnClick;
  LView.ActionText := FActionText;
  LView.OnActionClick := FOnActionClick;
  LView.Rounding := FRounding;
  LView.BackgroundColor := FBackgroundColor;
  LView.TitleColor := FTitleColor;
  LView.MessageColor := FMessageColor;
  LView.BorderColor := FBorderColor;
  LView.FontName := FFontName;
  LView.ShowIcon := FShowIcon;
  LView.ShowCloseButton := FShowCloseButton;
  LView.ShowProgressBar := FShowProgressBar;
  LView.PauseOnHover := FPauseOnHover;
  LView.CloseOnClick := FCloseOnClick;
  LView.Animate := FAnimate;
  if Assigned(FImage.Graphic) and (not FImage.Graphic.Empty) then
    LView.Image.Assign(FImage);

  TFluiToastManager.GetInstance.ShowToast(LView, FPosition);
end;

function TFluiToast.Title(const AValue: string): IFluiToast;
begin
  FTitle := AValue;
  Result := Self;
end;

function TFluiToast.TitleColor(const AValue: TColor): IFluiToast;
begin
  FTitleColor := AValue;
  FType := ftCustom;
  Result := Self;
end;

function TFluiToast.ToastType(const AValue: TFluiToastType): IFluiToast;
begin
  FType := AValue;
  Result := Self;
end;

end.
