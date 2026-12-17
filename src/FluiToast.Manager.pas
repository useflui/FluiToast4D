unit FluiToast.Manager;

interface

uses
  System.Generics.Collections, Vcl.Forms, FluiToast.Types, FluiToast.View,
  Vcl.Controls, Winapi.Windows, System.Classes, System.SysUtils, System.Math;

type
  TFluiToastManager = class
  private
    class var FInstance: TFluiToastManager;
  private
    FToasts: TList<TFluiToastView>;
    FPositions: TDictionary<TFluiToastView, TFluiToastPosition>;
    FMaxVisible: Integer;
    FMargin: Integer;
    FSpacing: Integer;
    constructor Create;
    procedure RepositionToasts(AParent: TWinControl);
    procedure OnToastClose(Sender: TObject);
    procedure OnToastDestroy(Sender: TObject);
    procedure EnforceMaxVisible(AParent: TWinControl; APosition: TFluiToastPosition);
  public
    destructor Destroy; override;
    class function GetInstance: TFluiToastManager;
    procedure ShowToast(AView: TFluiToastView; APosition: TFluiToastPosition);
    procedure CloseAll;
    property MaxVisible: Integer read FMaxVisible write FMaxVisible;
    property Margin: Integer read FMargin write FMargin;
    property Spacing: Integer read FSpacing write FSpacing;
  end;

implementation

{ TFluiToastManager }

constructor TFluiToastManager.Create;
begin
  inherited Create;
  FToasts := TList<TFluiToastView>.Create;
  FPositions := TDictionary<TFluiToastView, TFluiToastPosition>.Create;
  FMaxVisible := 5;
  FMargin := 20;
  FSpacing := 10;
end;

destructor TFluiToastManager.Destroy;
var
  I: Integer;
begin
  if Assigned(FToasts) then
  begin
    for I := FToasts.Count - 1 downto 0 do
    begin
      FToasts[I].OnClose := nil;
      FToasts[I].OnDestroyNotify := nil;
    end;
    FToasts.Free;
  end;
  FPositions.Free;
  inherited Destroy;
end;

class function TFluiToastManager.GetInstance: TFluiToastManager;
begin
  if not Assigned(FInstance) then
    FInstance := TFluiToastManager.Create;
  Result := FInstance;
end;

procedure TFluiToastManager.OnToastDestroy(Sender: TObject);
var
  LView: TFluiToastView;
begin
  if not (Sender is TFluiToastView) then
    Exit;

  LView := TFluiToastView(Sender);
  if Assigned(FPositions) then
    FPositions.Remove(LView);
  if Assigned(FToasts) then
    FToasts.Remove(LView);
end;

procedure TFluiToastManager.OnToastClose(Sender: TObject);
var
  LView: TFluiToastView;
  LParent: TWinControl;
begin
  if not (Sender is TFluiToastView) then
    Exit;

  LView := TFluiToastView(Sender);
  LParent := LView.Parent;

  FPositions.Remove(LView);
  FToasts.Remove(LView);

  if Assigned(LParent) and (not (csDestroying in LParent.ComponentState)) then
    RepositionToasts(LParent);
end;

procedure TFluiToastManager.EnforceMaxVisible(AParent: TWinControl;
  APosition: TFluiToastPosition);
var
  I, LCount: Integer;
  LPos: TFluiToastPosition;
  LOldest: TFluiToastView;
begin
  if FMaxVisible <= 0 then
    Exit;

  LCount := 0;
  LOldest := nil;
  for I := 0 to FToasts.Count - 1 do
  begin
    if (FToasts[I].Parent = AParent) and (not FToasts[I].IsClosing) and
       FPositions.TryGetValue(FToasts[I], LPos) and (LPos = APosition) then
    begin
      Inc(LCount);
      if LOldest = nil then
        LOldest := FToasts[I];
    end;
  end;

  if (LCount >= FMaxVisible) and Assigned(LOldest) then
    LOldest.Dismiss;
end;

procedure TFluiToastManager.RepositionToasts(AParent: TWinControl);
var
  I: Integer;
  LView: TFluiToastView;
  LPos: TFluiToastPosition;
  LTotalHeight: array[TFluiToastPosition] of Integer;
  LLeft, LTop: Integer;
begin
  if (AParent = nil) or (csDestroying in AParent.ComponentState) then
    Exit;

  for LPos := Low(TFluiToastPosition) to High(TFluiToastPosition) do
    LTotalHeight[LPos] := 0;

  for I := 0 to FToasts.Count - 1 do
  begin
    LView := FToasts[I];
    if (LView.Parent <> AParent) or LView.IsClosing or
       (not FPositions.TryGetValue(LView, LPos)) then
      Continue;

    case LPos of
      ftpTopRight:
        begin
          LLeft := AParent.ClientWidth - LView.Width - FMargin;
          LTop := FMargin + LTotalHeight[LPos];
        end;
      ftpTopLeft:
        begin
          LLeft := FMargin;
          LTop := FMargin + LTotalHeight[LPos];
        end;
      ftpBottomRight:
        begin
          LLeft := AParent.ClientWidth - LView.Width - FMargin;
          LTop := AParent.ClientHeight - LView.Height - FMargin - LTotalHeight[LPos];
        end;
      ftpBottomLeft:
        begin
          LLeft := FMargin;
          LTop := AParent.ClientHeight - LView.Height - FMargin - LTotalHeight[LPos];
        end;
      ftpTopCenter:
        begin
          LLeft := (AParent.ClientWidth - LView.Width) div 2;
          LTop := FMargin + LTotalHeight[LPos];
        end;
      ftpBottomCenter:
        begin
          LLeft := (AParent.ClientWidth - LView.Width) div 2;
          LTop := AParent.ClientHeight - LView.Height - FMargin - LTotalHeight[LPos];
        end;
    else
      begin
        LLeft := FMargin;
        LTop := FMargin;
      end;
    end;

    LLeft := Max(8, Min(LLeft, Max(8, AParent.ClientWidth - LView.Width - 8)));
    LTop := Max(8, Min(LTop, Max(8, AParent.ClientHeight - LView.Height - 8)));

    LView.Left := LLeft;
    LView.SetTargetTop(LTop);

    LTotalHeight[LPos] := LTotalHeight[LPos] + LView.Height + FSpacing;
  end;
end;

procedure TFluiToastManager.ShowToast(AView: TFluiToastView;
  APosition: TFluiToastPosition);
var
  LTargetForm: TForm;
begin
  LTargetForm := Screen.ActiveForm;
  if (not Assigned(LTargetForm)) or (csDestroying in LTargetForm.ComponentState) then
    LTargetForm := Application.MainForm;

  if (not Assigned(LTargetForm)) or (csDestroying in LTargetForm.ComponentState) then
  begin
    AView.Free;
    Exit;
  end;

  EnforceMaxVisible(LTargetForm, APosition);

  AView.Parent := LTargetForm;
  AView.OnClose := OnToastClose;
  AView.OnDestroyNotify := OnToastDestroy;

  FToasts.Add(AView);
  FPositions.Add(AView, APosition);

  AView.ShowToast;
  RepositionToasts(LTargetForm);
end;

procedure TFluiToastManager.CloseAll;
var
  I: Integer;
  LCopy: TArray<TFluiToastView>;
begin
  if FToasts.Count = 0 then
    Exit;

  LCopy := FToasts.ToArray;
  for I := 0 to High(LCopy) do
    if Assigned(LCopy[I]) then
      LCopy[I].Dismiss;
end;

initialization

finalization
  if Assigned(TFluiToastManager.FInstance) then
    FreeAndNil(TFluiToastManager.FInstance);

end.
