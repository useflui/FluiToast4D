unit FluiToast.View;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, System.Math,
  System.Types, System.UITypes, Vcl.Graphics, Vcl.Controls, Vcl.ExtCtrls, FluiToast.Types,
  Vcl.Imaging.pngimage, Vcl.Imaging.jpeg, Winapi.ActiveX;

const
  WM_FLUI_TOAST_FREE = WM_USER + 701;

type
  TFluiToastView = class(TCustomControl)
  private
    FOnClose: TNotifyEvent;
    FOnDestroyNotify: TNotifyEvent;
    FTitle: string;
    FMessage: string;
    FType: TFluiToastType;
    FDuration: Integer;
    FOnClick: TFluiToastAction;
    FActionText: string;
    FOnActionClick: TFluiToastAction;
    FTickTimer: TTimer;
    FBackgroundColor: TColor;
    FTitleColor: TColor;
    FMessageColor: TColor;
    FBorderColor: TColor;
    FAccentColor: TColor;
    FRounding: Integer;
    FFontName: string;
    FAlpha: Byte;
    FImage: TPicture;
    FShowIcon: Boolean;
    FShowCloseButton: Boolean;
    FShowProgressBar: Boolean;
    FPauseOnHover: Boolean;
    FCloseOnClick: Boolean;
    FAnimate: Boolean;
    FHovered: Boolean;
    FCloseHovered: Boolean;
    FActionHovered: Boolean;
    FClosing: Boolean;
    FDestroying: Boolean;
    FElapsedMs: Integer;
    FLastTick: Cardinal;
    FAnimProgress: Single;
    FAnimOut: Boolean;
    FTargetTop: Integer;
    FCloseRect: TRect;
    FActionRect: TRect;
    procedure SetImage(const Value: TPicture);
    procedure OnTickTimer(Sender: TObject);
    procedure BeginClose;
    procedure FinalizeClose;
    procedure ApplyTheme;
    procedure ApplyWindowRegion;
    procedure DrawVectorIcon(AGraphics: Pointer; const ARect: TRect);
    procedure DrawPictureGDIPlus(AGraphics: Pointer; const ARect: TRect);
    procedure WMFluiToastFree(var Message: TMessage); message WM_FLUI_TOAST_FREE;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure CMMouseEnter(var Message: TMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure ShowToast;
    procedure Dismiss;
    procedure SetTargetTop(ATop: Integer);
    property OnClose: TNotifyEvent read FOnClose write FOnClose;
    property OnDestroyNotify: TNotifyEvent read FOnDestroyNotify write FOnDestroyNotify;
    property Title: string read FTitle write FTitle;
    property Message: string read FMessage write FMessage;
    property ToastType: TFluiToastType read FType write FType;
    property Duration: Integer read FDuration write FDuration;
    property OnToastClick: TFluiToastAction read FOnClick write FOnClick;
    property ActionText: string read FActionText write FActionText;
    property OnActionClick: TFluiToastAction read FOnActionClick write FOnActionClick;
    property BackgroundColor: TColor read FBackgroundColor write FBackgroundColor;
    property TitleColor: TColor read FTitleColor write FTitleColor;
    property MessageColor: TColor read FMessageColor write FMessageColor;
    property BorderColor: TColor read FBorderColor write FBorderColor;
    property AccentColor: TColor read FAccentColor write FAccentColor;
    property Rounding: Integer read FRounding write FRounding;
    property FontName: string read FFontName write FFontName;
    property Image: TPicture read FImage write SetImage;
    property ShowIcon: Boolean read FShowIcon write FShowIcon;
    property ShowCloseButton: Boolean read FShowCloseButton write FShowCloseButton;
    property ShowProgressBar: Boolean read FShowProgressBar write FShowProgressBar;
    property PauseOnHover: Boolean read FPauseOnHover write FPauseOnHover;
    property CloseOnClick: Boolean read FCloseOnClick write FCloseOnClick;
    property Animate: Boolean read FAnimate write FAnimate;
    property IsClosing: Boolean read FClosing;
  end;

implementation

uses
  Winapi.GDIPOBJ, Winapi.GDIPAPI;

function ColorToGP(AColor: TColor; AAlpha: Byte = 255): TGPColor;
var
  LRGB: COLORREF;
begin
  LRGB := ColorToRGB(AColor);
  Result := MakeColor(AAlpha, GetRValue(LRGB), GetGValue(LRGB), GetBValue(LRGB));
end;

function CreateRoundedPath(X, Y, W, H, ARadius: Single): TGPGraphicsPath;
var
  LDiameter: Single;
begin
  Result := TGPGraphicsPath.Create;
  if (W <= 0) or (H <= 0) then
    Exit;

  LDiameter := ARadius * 2.0;
  if LDiameter > W then
    LDiameter := W;
  if LDiameter > H then
    LDiameter := H;

  if LDiameter < 1.0 then
  begin
    Result.AddRectangle(MakeRect(X, Y, W, H));
    Exit;
  end;

  Result.StartFigure;
  Result.AddArc(X, Y, LDiameter, LDiameter, 180, 90);
  Result.AddArc(X + W - LDiameter, Y, LDiameter, LDiameter, 270, 90);
  Result.AddArc(X + W - LDiameter, Y + H - LDiameter, LDiameter, LDiameter, 0, 90);
  Result.AddArc(X, Y + H - LDiameter, LDiameter, LDiameter, 90, 90);
  Result.CloseFigure;
end;

{ TFluiToastView }

constructor TFluiToastView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle - [csOpaque];
  Width := 360;
  Height := 76;
  DoubleBuffered := True;
  Cursor := crHandPoint;

  FDuration := 3500;
  FRounding := 14;
  FFontName := 'Google Sans';
  FAlpha := 255;

  FBackgroundColor := COLOR_BACKGROUND_DEFAULT;
  FTitleColor := COLOR_TEXT_TITLE;
  FMessageColor := COLOR_TEXT_MESSAGE;
  FBorderColor := COLOR_BORDER_DEFAULT;
  FAccentColor := COLOR_ACCENT_DEFAULT;

  FShowIcon := True;
  FShowCloseButton := True;
  FShowProgressBar := True;
  FPauseOnHover := True;
  FCloseOnClick := True;
  FAnimate := True;
  FHovered := False;
  FCloseHovered := False;
  FActionHovered := False;
  FClosing := False;
  FDestroying := False;
  FElapsedMs := 0;
  FAnimProgress := 1.0;
  FAnimOut := False;
  FTargetTop := 0;
  FCloseRect := Rect(0, 0, 0, 0);
  FActionRect := Rect(0, 0, 0, 0);

  FTickTimer := TTimer.Create(Self);
  FTickTimer.Enabled := False;
  FTickTimer.Interval := 16;
  FTickTimer.OnTimer := OnTickTimer;

  FImage := TPicture.Create;
end;

destructor TFluiToastView.Destroy;
begin
  FDestroying := True;
  if Assigned(FTickTimer) then
    FTickTimer.Enabled := False;
  if Assigned(FOnDestroyNotify) then
    FOnDestroyNotify(Self);
  FImage.Free;
  inherited Destroy;
end;

procedure TFluiToastView.SetImage(const Value: TPicture);
begin
  FImage.Assign(Value);
end;

procedure TFluiToastView.SetTargetTop(ATop: Integer);
begin
  FTargetTop := ATop;
  if (not FAnimate) or (FAnimProgress >= 1.0) then
    Top := ATop;
end;

procedure TFluiToastView.ApplyWindowRegion;
var
  LRgn: HRGN;
  LDiameter: Integer;
begin
  if not HandleAllocated then
    Exit;
  if (Width <= 0) or (Height <= 0) then
    Exit;

  // FRounding mantem compatibilidade: valores altos (>= 24) atuam como raio maximo limitado pela altura
  LDiameter := FRounding;
  if LDiameter < 0 then
    LDiameter := 0;
  if LDiameter > Height then
    LDiameter := Height;
  if LDiameter > Width then
    LDiameter := Width;

  if LDiameter >= 2 then
    LRgn := CreateRoundRectRgn(0, 0, Width + 1, Height + 1, LDiameter, LDiameter)
  else
    LRgn := CreateRectRgn(0, 0, Width, Height);

  SetWindowRgn(Handle, LRgn, True);
end;

procedure TFluiToastView.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1;
end;

procedure TFluiToastView.Resize;
begin
  inherited Resize;
  ApplyWindowRegion;
  Invalidate;
end;

procedure TFluiToastView.CMMouseEnter(var Message: TMessage);
begin
  inherited;
  FHovered := True;
  Invalidate;
end;

procedure TFluiToastView.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  FHovered := False;
  FCloseHovered := False;
  FActionHovered := False;
  FLastTick := GetTickCount;
  Invalidate;
end;

procedure TFluiToastView.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  LNewCloseHover, LNewActionHover: Boolean;
begin
  inherited MouseMove(Shift, X, Y);
  LNewCloseHover := FShowCloseButton and PtInRect(FCloseRect, Point(X, Y));
  LNewActionHover := (FActionText <> '') and PtInRect(FActionRect, Point(X, Y));
  if (LNewCloseHover <> FCloseHovered) or (LNewActionHover <> FActionHovered) then
  begin
    FCloseHovered := LNewCloseHover;
    FActionHovered := LNewActionHover;
    Invalidate;
  end;
end;

procedure TFluiToastView.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  LPt: TPoint;
  LAction: TFluiToastAction;
begin
  inherited MouseUp(Button, Shift, X, Y);
  if (Button <> mbLeft) or FClosing then
    Exit;

  LPt := Point(X, Y);

  // Clique no botao fechar (X)
  if FShowCloseButton and PtInRect(FCloseRect, LPt) then
  begin
    BeginClose;
    Exit;
  end;

  // Clique no botao de acao (ex.: "Desfazer")
  if (FActionText <> '') and PtInRect(FActionRect, LPt) then
  begin
    LAction := FOnActionClick;
    BeginClose;
    if Assigned(LAction) then
      LAction();
    Exit;
  end;

  // Clique no corpo do toast
  LAction := FOnClick;
  if FCloseOnClick then
    BeginClose;
  if Assigned(LAction) then
    LAction();
end;

procedure TFluiToastView.Dismiss;
begin
  BeginClose;
end;

procedure TFluiToastView.BeginClose;
begin
  if FClosing or FDestroying then
    Exit;

  FClosing := True;
  if FAnimate and HandleAllocated and Visible then
  begin
    FAnimOut := True;
    FAnimProgress := 1.0;
    FTickTimer.Enabled := True;
  end
  else
    FinalizeClose;
end;

procedure TFluiToastView.FinalizeClose;
begin
  if FDestroying then
    Exit;

  FClosing := True;
  if Assigned(FTickTimer) then
    FTickTimer.Enabled := False;

  Visible := False;

  if Assigned(FOnClose) then
    FOnClose(Self);

  if HandleAllocated then
    PostMessage(Handle, WM_FLUI_TOAST_FREE, 0, 0)
  else
    Free;
end;

procedure TFluiToastView.WMFluiToastFree(var Message: TMessage);
begin
  if not FDestroying then
    Free;
end;

procedure TFluiToastView.OnTickTimer(Sender: TObject);
var
  LNow: Cardinal;
  LDelta: Integer;
  LEased: Single;
  LOffset: Integer;
  LNeedPaint: Boolean;
begin
  if FDestroying then
    Exit;

  LNow := GetTickCount;
  LDelta := Integer(LNow - FLastTick);
  if (LDelta < 0) or (LDelta > 200) then
    LDelta := 16;
  FLastTick := LNow;
  LNeedPaint := False;

  // Animacao de saida
  if FAnimOut then
  begin
    FAnimProgress := FAnimProgress - (LDelta / 170.0);
    if FAnimProgress <= 0.0 then
    begin
      FAnimProgress := 0.0;
      FinalizeClose;
      Exit;
    end;
    LOffset := Round((1.0 - FAnimProgress) * 18.0);
    Top := FTargetTop + LOffset;
    FAlpha := Byte(EnsureRange(Round(255.0 * FAnimProgress), 0, 255));
    Invalidate;
    Exit;
  end;

  // Animacao de entrada (EaseOutCubic)
  if FAnimate and (FAnimProgress < 1.0) then
  begin
    FAnimProgress := Min(1.0, FAnimProgress + (LDelta / 220.0));
    LEased := 1.0 - Power(1.0 - FAnimProgress, 3.0);
    LOffset := Round((1.0 - LEased) * 18.0);
    Top := FTargetTop + LOffset;
    FAlpha := Byte(EnsureRange(Round(255.0 * LEased), 0, 255));
    LNeedPaint := True;
  end
  else
  begin
    FAlpha := 255;
    if Top <> FTargetTop then
      Top := FTargetTop;
  end;

  // Contagem regressiva de duracao (pausa no hover se configurado)
  if (FDuration > 0) and (not (FPauseOnHover and FHovered)) then
  begin
    FElapsedMs := FElapsedMs + LDelta;
    if FShowProgressBar then
      LNeedPaint := True;

    if FElapsedMs >= FDuration then
    begin
      BeginClose;
      Exit;
    end;
  end;

  if LNeedPaint then
    Invalidate;
end;

procedure TFluiToastView.DrawPictureGDIPlus(AGraphics: Pointer; const ARect: TRect);
var
  LGraphics: TGPGraphics;
  LMemStream: TMemoryStream;
  LStreamAdapter: IStream;
  LGPImage: TGPImage;
begin
  if not (Assigned(FImage.Graphic) and (not FImage.Graphic.Empty)) then
    Exit;

  LGraphics := TGPGraphics(AGraphics);
  LMemStream := TMemoryStream.Create;
  try
    FImage.Graphic.SaveToStream(LMemStream);
    LMemStream.Position := 0;
    LStreamAdapter := TStreamAdapter.Create(LMemStream, soReference);
    LGPImage := TGPImage.Create(LStreamAdapter);
    try
      if LGPImage.GetLastStatus = Ok then
      begin
        LGraphics.SetInterpolationMode(InterpolationModeHighQualityBicubic);
        LGraphics.DrawImage(LGPImage, ARect.Left, ARect.Top,
          ARect.Right - ARect.Left, ARect.Bottom - ARect.Top);
      end
      else
        Canvas.StretchDraw(ARect, FImage.Graphic);
    finally
      LGPImage.Free;
    end;
  finally
    LMemStream.Free;
  end;
end;

procedure TFluiToastView.DrawVectorIcon(AGraphics: Pointer; const ARect: TRect);
var
  LGraphics: TGPGraphics;
  LBrush: TGPSolidBrush;
  LPen: TGPPen;
  LCx, LCy, LR: Single;
  LTGPColor, LBadgeColor: TGPColor;
  LTriPts: array[0..2] of TGPPointF;
begin
  LGraphics := TGPGraphics(AGraphics);
  LCx := (ARect.Left + ARect.Right) / 2.0;
  LCy := (ARect.Top + ARect.Bottom) / 2.0;
  LR := Min(ARect.Right - ARect.Left, ARect.Bottom - ARect.Top) / 2.0;

  if FType = ftWarning then
  begin
    LBadgeColor := ColorToGP(FAccentColor, 42);
    LTGPColor := ColorToGP(FTitleColor, FAlpha);
  end
  else if FType = ftCustom then
  begin
    LBadgeColor := ColorToGP(FAccentColor, 32);
    LTGPColor := ColorToGP(FAccentColor, FAlpha);
  end
  else
  begin
    LBadgeColor := MakeColor(48, 255, 255, 255);
    LTGPColor := MakeColor(FAlpha, 255, 255, 255);
  end;

  // Circulo suave de fundo do icone
  LBrush := TGPSolidBrush.Create(LBadgeColor);
  try
    LGraphics.FillEllipse(LBrush, LCx - LR, LCy - LR, LR * 2.0, LR * 2.0);
  finally
    LBrush.Free;
  end;

  LPen := TGPPen.Create(LTGPColor, 2.0);
  try
    LPen.SetStartCap(LineCapRound);
    LPen.SetEndCap(LineCapRound);
    LPen.SetLineJoin(LineJoinRound);

    case FType of
      ftSuccess:
        begin
          LGraphics.DrawLine(LPen, LCx - 5.0, LCy + 0.5, LCx - 1.5, LCy + 4.0);
          LGraphics.DrawLine(LPen, LCx - 1.5, LCy + 4.0, LCx + 5.5, LCy - 4.0);
        end;
      ftError:
        begin
          LGraphics.DrawLine(LPen, LCx - 4.2, LCy - 4.2, LCx + 4.2, LCy + 4.2);
          LGraphics.DrawLine(LPen, LCx + 4.2, LCy - 4.2, LCx - 4.2, LCy + 4.2);
        end;
      ftWarning:
        begin
          LTriPts[0] := MakePoint(LCx, LCy - 6.2);
          LTriPts[1] := MakePoint(LCx + 6.5, LCy + 5.2);
          LTriPts[2] := MakePoint(LCx - 6.5, LCy + 5.2);
          LPen.SetWidth(1.7);
          LGraphics.DrawPolygon(LPen, PGPPointF(@LTriPts[0]), 3);
          LGraphics.DrawLine(LPen, LCx, LCy - 2.0, LCx, LCy + 1.5);
          LBrush := TGPSolidBrush.Create(LTGPColor);
          try
            LGraphics.FillEllipse(LBrush, LCx - 1.1, LCy + 2.8, 2.2, 2.2);
          finally
            LBrush.Free;
          end;
        end;
    else
      // ftInfo / ftCustom
      begin
        LBrush := TGPSolidBrush.Create(LTGPColor);
        try
          LGraphics.FillEllipse(LBrush, LCx - 1.2, LCy - 5.2, 2.4, 2.4);
        finally
          LBrush.Free;
        end;
        LGraphics.DrawLine(LPen, LCx, LCy - 1.0, LCx, LCy + 5.0);
      end;
    end;
  finally
    LPen.Free;
  end;
end;

procedure TFluiToastView.Paint;
var
  LRect: TRect;
  LGraphics: TGPGraphics;
  LPath, LBtnPath: TGPGraphicsPath;
  LBrush: TGPSolidBrush;
  LPen: TGPPen;
  LRadius: Single;
  LImgRect: TRect;
  LTextLeft, LTextRight: Integer;
  LHasImage, LHasIcon: Boolean;
  LProgressRatio, LBarWidth: Single;
  LCloseCx, LCloseCy: Single;
  LClosePenColor, LCloseHoverBg: TGPColor;
  LActionW, LActionH: Integer;
  LActionBg: TGPColor;
begin
  if (Width <= 1) or (Height <= 1) then
    Exit;

  LHasImage := Assigned(FImage.Graphic) and (not FImage.Graphic.Empty);
  LHasIcon := LHasImage or (FShowIcon and (FType <> ftCustom));

  // Calcula retangulos interativos
  if FShowCloseButton then
    FCloseRect := Rect(Width - 30, 10, Width - 10, 30)
  else
    FCloseRect := Rect(0, 0, 0, 0);

  if FActionText <> '' then
  begin
    Canvas.Font.Name := FFontName;
    Canvas.Font.Size := 8;
    Canvas.Font.Style := [fsBold];
    LActionW := Max(64, Canvas.TextWidth(FActionText) + 20);
    LActionH := 24;
    if FShowCloseButton then
      FActionRect := Rect(Width - LActionW - 34, (Height - LActionH) div 2,
        Width - 34, ((Height - LActionH) div 2) + LActionH)
    else
      FActionRect := Rect(Width - LActionW - 14, (Height - LActionH) div 2,
        Width - 14, ((Height - LActionH) div 2) + LActionH);
  end
  else
    FActionRect := Rect(0, 0, 0, 0);

  LGraphics := TGPGraphics.Create(Canvas.Handle);
  try
    LGraphics.SetSmoothingMode(SmoothingModeHighQuality);
    LGraphics.SetPixelOffsetMode(PixelOffsetModeHighQuality);

    // Converte diametro legado FRounding para raio seguro
    LRadius := FRounding / 2.0;
    if LRadius < 0 then
      LRadius := 0;
    if LRadius > (Height / 2.0) then
      LRadius := Height / 2.0;
    if LRadius > (Width / 2.0) then
      LRadius := Width / 2.0;

    LPath := CreateRoundedPath(0.5, 0.5, Width - 1.0, Height - 1.0, LRadius);
    try
      // 1. Fundo
      LBrush := TGPSolidBrush.Create(ColorToGP(FBackgroundColor, FAlpha));
      try
        LGraphics.FillPath(LBrush, LPath);
      finally
        LBrush.Free;
      end;

      // 2. Barra de progresso de duracao recortada dentro do caminho arredondado
      if FShowProgressBar and (FDuration > 0) then
      begin
        LProgressRatio := 1.0 - (FElapsedMs / FDuration);
        if LProgressRatio < 0.0 then
          LProgressRatio := 0.0;
        if LProgressRatio > 1.0 then
          LProgressRatio := 1.0;

        LGraphics.SetClip(LPath);
        try
          // Trilha sutil
          LBrush := TGPSolidBrush.Create(ColorToGP(FAccentColor, 40));
          try
            LGraphics.FillRectangle(LBrush, 0.0, Height - 3.5, Width * 1.0, 3.5);
          finally
            LBrush.Free;
          end;

          // Preenchimento ativo
          LBarWidth := Width * LProgressRatio;
          if LBarWidth > 0.5 then
          begin
            LBrush := TGPSolidBrush.Create(ColorToGP(FAccentColor, FAlpha));
            try
              LGraphics.FillRectangle(LBrush, 0.0, Height - 3.5, LBarWidth, 3.5);
            finally
              LBrush.Free;
            end;
          end;
        finally
          LGraphics.ResetClip;
        end;
      end;

      // 3. Icone (Imagem customizada ou icone vetorial semantico)
      if LHasIcon then
      begin
        LImgRect := Rect(14, (Height - 28) div 2, 14 + 28, ((Height - 28) div 2) + 28);
        if LHasImage then
          DrawPictureGDIPlus(LGraphics, LImgRect)
        else
          DrawVectorIcon(LGraphics, LImgRect);
      end;

      // 4. Botao de acao opcional (pill)
      if FActionText <> '' then
      begin
        if FType in [ftSuccess, ftError, ftInfo] then
        begin
          if FActionHovered then
            LActionBg := MakeColor(85, 255, 255, 255)
          else
            LActionBg := MakeColor(52, 255, 255, 255);
        end
        else
        begin
          if FActionHovered then
            LActionBg := ColorToGP(FAccentColor, 55)
          else
            LActionBg := ColorToGP(FAccentColor, 32);
        end;

        LBtnPath := CreateRoundedPath(FActionRect.Left, FActionRect.Top,
          FActionRect.Right - FActionRect.Left,
          FActionRect.Bottom - FActionRect.Top, 6.0);
        try
          LBrush := TGPSolidBrush.Create(LActionBg);
          try
            LGraphics.FillPath(LBrush, LBtnPath);
          finally
            LBrush.Free;
          end;
        finally
          LBtnPath.Free;
        end;
      end;

      // 5. Botao fechar (X)
      if FShowCloseButton then
      begin
        LCloseCx := (FCloseRect.Left + FCloseRect.Right) / 2.0;
        LCloseCy := (FCloseRect.Top + FCloseRect.Bottom) / 2.0;

        if FCloseHovered then
        begin
          if FType in [ftSuccess, ftError, ftInfo] then
            LCloseHoverBg := MakeColor(55, 255, 255, 255)
          else
            LCloseHoverBg := MakeColor(32, 24, 24, 27);

          LBrush := TGPSolidBrush.Create(LCloseHoverBg);
          try
            LGraphics.FillEllipse(LBrush, FCloseRect.Left * 1.0, FCloseRect.Top * 1.0,
              (FCloseRect.Right - FCloseRect.Left) * 1.0,
              (FCloseRect.Bottom - FCloseRect.Top) * 1.0);
          finally
            LBrush.Free;
          end;
        end;

        if FCloseHovered then
          LClosePenColor := ColorToGP(FTitleColor, 240)
        else
          LClosePenColor := ColorToGP(FTitleColor, 165);

        LPen := TGPPen.Create(LClosePenColor, 1.5);
        try
          LPen.SetStartCap(LineCapRound);
          LPen.SetEndCap(LineCapRound);
          LGraphics.DrawLine(LPen, LCloseCx - 3.5, LCloseCy - 3.5, LCloseCx + 3.5, LCloseCy + 3.5);
          LGraphics.DrawLine(LPen, LCloseCx + 3.5, LCloseCy - 3.5, LCloseCx - 3.5, LCloseCy + 3.5);
        finally
          LPen.Free;
        end;
      end;

      // 6. Borda anti-aliased
      LPen := TGPPen.Create(ColorToGP(FBorderColor, FAlpha), 1.2);
      try
        LGraphics.DrawPath(LPen, LPath);
      finally
        LPen.Free;
      end;
    finally
      LPath.Free;
    end;
  finally
    LGraphics.Free;
  end;

  // 7. Textos (Titulo, Mensagem e Rotulo do Botao de Acao)
  LTextLeft := 16;
  if LHasIcon then
    LTextLeft := 14 + 28 + 12;

  if FActionText <> '' then
    LTextRight := FActionRect.Left - 10
  else if FShowCloseButton then
    LTextRight := FCloseRect.Left - 6
  else
    LTextRight := Width - 16;

  if LTextRight < LTextLeft + 40 then
    LTextRight := LTextLeft + 40;

  Canvas.Brush.Style := bsClear;
  Canvas.Font.Name := FFontName;
  Canvas.Font.Size := 10;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Color := FTitleColor;

  LRect := Rect(LTextLeft, 0, LTextRight, Height - 4);
  if Trim(FMessage) = '' then
  begin
    Canvas.TextRect(LRect, FTitle, [tfLeft, tfVerticalCenter, tfSingleLine, tfEndEllipsis]);
  end
  else
  begin
    LRect.Top := 13;
    LRect.Bottom := LRect.Top + Canvas.TextHeight(FTitle) + 2;
    Canvas.TextRect(LRect, FTitle, [tfLeft, tfTop, tfSingleLine, tfEndEllipsis]);

    Canvas.Font.Style := [];
    Canvas.Font.Size := 9;
    Canvas.Font.Color := FMessageColor;
    LRect.Top := LRect.Bottom + 2;
    LRect.Bottom := Height - 12;
    Canvas.TextRect(LRect, FMessage, [tfLeft, tfTop, tfWordBreak]);
  end;

  if FActionText <> '' then
  begin
    Canvas.Font.Name := FFontName;
    Canvas.Font.Size := 8;
    Canvas.Font.Style := [fsBold];
    Canvas.Font.Color := FTitleColor;
    LRect := FActionRect;
    Canvas.TextRect(LRect, FActionText, [tfCenter, tfVerticalCenter, tfSingleLine]);
  end;
end;

procedure TFluiToastView.ShowToast;
var
  LRect: TRect;
  LTitleHeight, LMsgHeight: Integer;
  LTextLeft, LTextRight, LActionReserve: Integer;
  LHasIcon: Boolean;
begin
  ApplyTheme;
  HandleNeeded;

  LHasIcon := (Assigned(FImage.Graphic) and (not FImage.Graphic.Empty)) or
    (FShowIcon and (FType <> ftCustom));

  LTextLeft := 16;
  if LHasIcon then
    LTextLeft := 14 + 28 + 12;

  LActionReserve := 0;
  if FActionText <> '' then
  begin
    Canvas.Font.Name := FFontName;
    Canvas.Font.Size := 8;
    Canvas.Font.Style := [fsBold];
    LActionReserve := Max(64, Canvas.TextWidth(FActionText) + 20) + 14;
  end;

  if FShowCloseButton then
    LTextRight := Width - 34 - LActionReserve
  else
    LTextRight := Width - 16 - LActionReserve;

  if LTextRight < LTextLeft + 60 then
    LTextRight := LTextLeft + 60;

  Canvas.Font.Name := FFontName;
  Canvas.Font.Size := 10;
  Canvas.Font.Style := [fsBold];
  LRect := Rect(LTextLeft, 0, LTextRight, 0);
  Canvas.TextRect(LRect, FTitle, [tfLeft, tfTop, tfSingleLine, tfCalcRect]);
  LTitleHeight := LRect.Bottom - LRect.Top;

  if Trim(FMessage) <> '' then
  begin
    Canvas.Font.Style := [];
    Canvas.Font.Size := 9;
    LRect := Rect(LTextLeft, 0, LTextRight, 0);
    Canvas.TextRect(LRect, FMessage, [tfLeft, tfTop, tfWordBreak, tfCalcRect]);
    LMsgHeight := LRect.Bottom - LRect.Top;

    Height := 13 + LTitleHeight + 4 + LMsgHeight + 16;
  end
  else
    Height := 58;

  if Height < 58 then
    Height := 58;

  ApplyWindowRegion;

  FElapsedMs := 0;
  FClosing := False;
  FAnimOut := False;
  FLastTick := GetTickCount;

  if FAnimate then
  begin
    FAnimProgress := 0.0;
    FAlpha := 0;
  end
  else
  begin
    FAnimProgress := 1.0;
    FAlpha := 255;
  end;

  Visible := True;
  BringToFront;

  if (FDuration > 0) or FAnimate then
    FTickTimer.Enabled := True;
end;

procedure TFluiToastView.ApplyTheme;
begin
  case FType of
    ftSuccess:
      begin
        FBackgroundColor := COLOR_SUCCESS_BG;
        FBorderColor := COLOR_SUCCESS_BORDER;
        FTitleColor := COLOR_SUCCESS_TEXT;
        FMessageColor := COLOR_SUCCESS_SUBTEXT;
        FAccentColor := COLOR_SUCCESS_ACCENT;
      end;
    ftError:
      begin
        FBackgroundColor := COLOR_ERROR_BG;
        FBorderColor := COLOR_ERROR_BORDER;
        FTitleColor := COLOR_ERROR_TEXT;
        FMessageColor := COLOR_ERROR_SUBTEXT;
        FAccentColor := COLOR_ERROR_ACCENT;
      end;
    ftWarning:
      begin
        FBackgroundColor := COLOR_WARNING_BG;
        FBorderColor := COLOR_WARNING_BORDER;
        FTitleColor := COLOR_WARNING_TEXT;
        FMessageColor := COLOR_WARNING_SUBTEXT;
        FAccentColor := COLOR_WARNING_ACCENT;
      end;
    ftInfo:
      begin
        FBackgroundColor := COLOR_INFO_BG;
        FBorderColor := COLOR_INFO_BORDER;
        FTitleColor := COLOR_INFO_TEXT;
        FMessageColor := COLOR_INFO_SUBTEXT;
        FAccentColor := COLOR_INFO_ACCENT;
      end;
    ftCustom:
      begin
        FAccentColor := COLOR_ACCENT_DEFAULT;
      end;
  end;
end;

end.
