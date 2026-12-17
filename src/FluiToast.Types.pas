unit FluiToast.Types;

interface

uses
  System.UITypes, System.Classes, Vcl.Graphics, Vcl.ExtCtrls,
  Vcl.Imaging.pngimage, Vcl.Imaging.jpeg;

type
  TFluiToastType = (ftCustom, ftInfo, ftSuccess, ftWarning, ftError);

  TFluiToastPosition = (ftpTopRight, ftpTopLeft, ftpBottomRight, ftpBottomLeft,
    ftpTopCenter, ftpBottomCenter);

  TFluiToastAction = reference to procedure;

  TFluiToastTheme = record
    BackgroundColor: TColor;
    TitleColor: TColor;
    MessageColor: TColor;
    BorderColor: TColor;
    AccentColor: TColor;
    Rounding: Integer;
  end;

  IFluiToast = interface
    ['{7D8B5C2A-1E3F-4B9D-9A12-8C4E5D6F7F8E}']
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
  end;

const
  // Cores em formato Delphi TColor ($00BBGGRR)
  COLOR_BACKGROUND_DEFAULT = $00FFFFFF; // #FFFFFF
  COLOR_TEXT_TITLE         = $001B1818; // #18181B (Zinc-900)
  COLOR_TEXT_MESSAGE       = $007A7171; // #71717A (Zinc-500)
  COLOR_BORDER_DEFAULT     = $00E7E4E4; // #E4E4E7 (Zinc-200)
  COLOR_ACCENT_DEFAULT     = $00EB6325; // #2563EB (Blue-600)

  COLOR_SUCCESS_BG         = $00465F06; // #065F46 (Emerald-800)
  COLOR_SUCCESS_BORDER     = $00699605; // #059669 (Emerald-600)
  COLOR_SUCCESS_TEXT       = $00FFFFFF; // #FFFFFF
  COLOR_SUCCESS_SUBTEXT    = $00E5FAD1; // #D1FAE5 (Emerald-100)
  COLOR_SUCCESS_ACCENT     = $0099D334; // #34D399 (Emerald-400)

  COLOR_ERROR_BG           = $001B1B99; // #991B1B (Red-800)
  COLOR_ERROR_BORDER       = $002626DC; // #DC2626 (Red-600)
  COLOR_ERROR_TEXT         = $00FFFFFF; // #FFFFFF
  COLOR_ERROR_SUBTEXT      = $00E2E2FE; // #FEE2E2 (Red-100)
  COLOR_ERROR_ACCENT       = $007171F8; // #F87171 (Red-400)

  COLOR_WARNING_BG         = $00C7F3FE; // #FEF3C7 (Amber-100)
  COLOR_WARNING_BORDER     = $0024BFFB; // #FBBF24 (Amber-400)
  COLOR_WARNING_TEXT       = $000F3578; // #78350F (Amber-900)
  COLOR_WARNING_SUBTEXT    = $000E4092; // #92400E (Amber-800)
  COLOR_WARNING_ACCENT     = $000677D9; // #D97706 (Amber-600)

  COLOR_INFO_BG            = $00AF401E; // #1E40AF (Blue-800)
  COLOR_INFO_BORDER        = $00EB6325; // #2563EB (Blue-600)
  COLOR_INFO_TEXT          = $00FFFFFF; // #FFFFFF
  COLOR_INFO_SUBTEXT       = $00FEEADB; // #DBEAFE (Blue-100)
  COLOR_INFO_ACCENT        = $00FA9360; // #60A5FA (Blue-400)

implementation

end.
