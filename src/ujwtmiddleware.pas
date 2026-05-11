{$MODE DELPHI}{$H+}
unit uJWTMiddleware;

interface

uses
    Horse;

function RequireAuth(Req: THorseRequest; Res: THorseResponse): boolean;

implementation

uses
    SysUtils,
    Classes,
    fpjwt,
    base64,
    HlpIHashInfo,
    HlpConverters,
    HlpHashFactory,
    uAuth;

function HexToAscii(const HexStr: string): ansistring;
var
    B: byte;
    Cmd: string;
    I, L: integer;
begin
    Result := '';
    Cmd := Trim(HexStr);
    I := 1;
    L := Length(Cmd);
    while I < L do
      begin
        B := StrToInt('$' + Copy(Cmd, I, 2));
        Result := Result + ansichar(Chr(B));
        Inc(I, 2);
      end;
end;

function ValidateJWT(const Token, Secret: string): boolean;
var
    Parts: TStringList;
    LJWT: TJWT;
    LHMAC: IHMAC;
    LSignCalc: string;
    LHeaderPayload: string;
begin
    Result := False;
    Parts := TStringList.Create;
      try
        Parts.Delimiter := '.';
        Parts.StrictDelimiter := True;
        Parts.DelimitedText := Token;

        if Parts.Count <> 3 then Exit;

        LHeaderPayload := Parts[0] + '.' + Parts[1];

        LJWT := TJWT.Create;
          try
            LJWT.JOSE.alg := 'HS256';
            LJWT.JOSE.typ := 'JWT';

            LHMAC := THashFactory.THMAC.CreateHMAC(THashFactory.TCrypto.CreateSHA2_256);
            LHMAC.Key := TConverters.ConvertStringToBytes(UTF8Encode(Secret), TEncoding.UTF8);

            LSignCalc := HexToAscii(TConverters.ConvertBytesToHexString(
                LHMAC.ComputeString(UTF8Encode(LHeaderPayload), TEncoding.UTF8).GetBytes,
                False));

            LSignCalc := LJWT.Base64ToBase64URL(EncodeStringBase64(LSignCalc));
            Result := (LSignCalc = Parts[2]);
          finally
            LJWT.Free;
          end;
      finally
        Parts.Free;
      end;
end;

function RequireAuth(Req: THorseRequest; Res: THorseResponse): boolean;
var
    AuthHeader: string;
    Token: string;
begin
    Result := False;

    AuthHeader := Req.Headers['authorization'];
    if AuthHeader = '' then
      begin
        Res.Status(401);
        Res.ContentType('application/json');
        Res.Send('{"error":"Token nao informado"}');
        Exit;
      end;

    if Pos('Bearer ', AuthHeader) <> 1 then
      begin
        Res.Status(401);
        Res.ContentType('application/json');
        Res.Send('{"error":"Formato de token invalido"}');
        Exit;
      end;

    Token := Copy(AuthHeader, 8, Length(AuthHeader));

    if not ValidateJWT(Token, JWT_SECRET) then
      begin
        Res.Status(401);
        Res.ContentType('application/json');
        Res.Send('{"error":"Token invalido"}');
        Exit;
      end;

    Result := True;
end;

end.
