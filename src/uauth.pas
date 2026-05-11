{$MODE DELPHI}{$H+}
unit uAuth;

interface

uses
    Horse;

const
    JWT_SECRET = 'minha-chave-secreta-2026';

procedure RegisterAuthRoutes;

implementation

uses
    SysUtils,
    DateUtils,
    fpjwt,
    base64,
    sqldb,
    pqconnection,
    HlpIHashInfo,
    HlpConverters,
    HlpHashFactory,
    uDatabase;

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

function GenerateJWT(const Secret, Subject: string): string;
var
    LJWT: TJWT;
    LHMAC: IHMAC;
    LSignCalc: string;
begin
    LJWT := TJWT.Create;
      try
        LJWT.JOSE.alg := 'HS256';
        LJWT.JOSE.typ := 'JWT';
        LJWT.Claims.sub := Subject;
        LJWT.Claims.iat := DateTimeToUnix(Now);
        LJWT.Claims.exp := DateTimeToUnix(IncHour(Now, 2));

        LHMAC := THashFactory.THMAC.CreateHMAC(THashFactory.TCrypto.CreateSHA2_256);
        LHMAC.Key := TConverters.ConvertStringToBytes(UTF8Encode(Secret),
            TEncoding.UTF8);

        LSignCalc := HexToAscii(TConverters.ConvertBytesToHexString(
            LHMAC.ComputeString(UTF8Encode(Trim(LJWT.AsString)),
            TEncoding.UTF8).GetBytes, False));

        LSignCalc := LJWT.Base64ToBase64URL(EncodeStringBase64(LSignCalc));
        Result := LJWT.AsString + '.' + LSignCalc;
      finally
        LJWT.Free;
      end;
end;

function ExtractJSON(const Body, Field: string): string;
var
    Key: string;
    Pos1: integer;
    SubStr: string;
    Pos2: integer;
    Pos3: integer;
begin
    Result := '';
    Key := '"' + Field + '"';
    Pos1 := Pos(Key, Body);
    if Pos1 = 0 then Exit;

    // Pula o nome do campo
    SubStr := Copy(Body, Pos1 + Length(Key), Length(Body));

    // Acha a primeira aspas — inicio do valor
    Pos2 := Pos('"', SubStr);
    if Pos2 = 0 then Exit;

    // Pula a aspas de abertura
    SubStr := Copy(SubStr, Pos2 + 1, Length(SubStr));

    // Acha a aspas de fechamento
    Pos3 := Pos('"', SubStr);
    if Pos3 = 0 then Exit;

    Result := Copy(SubStr, 1, Pos3 - 1);
end;

procedure PostLogin(Req: THorseRequest; Res: THorseResponse);
var
    Body: string;
    Email: string;
    Password: string;
    Conn: TPQConnection;
    Qry: TSQLQuery;
    Token: string;
begin
    Body := Req.Body;
    WriteLn('BODY RECEBIDO: [' + Body + ']');  // linha temporária
    if Body = '' then
      begin
        Res.Status(400);
        Res.ContentType('application/json');
        Res.Send('{"error":"Body nao pode ser vazio"}');
        Exit;
      end;

    Email := ExtractJSON(Body, 'email');
    Password := ExtractJSON(Body, 'password');

    if (Email = '') or (Password = '') then
      begin
        Res.Status(400);
        Res.ContentType('application/json');
        Res.Send('{"error":"Email e password sao obrigatorios"}');
        Exit;
      end;

    Conn := GetConnection;
    Qry := TSQLQuery.Create(nil);
      try
        Qry.DataBase := Conn;
        Qry.SQL.Text :=
            'SELECT id, name FROM users WHERE email = :email AND password = :password';
        Qry.ParamByName('email').AsString := Email;
        Qry.ParamByName('password').AsString := Password;
        Qry.Open;

        if Qry.EOF then
          begin
            Res.Status(401);
            Res.ContentType('application/json');
            Res.Send('{"error":"Email ou senha invalidos"}');
            Exit;
          end;

        Token := GenerateJWT(JWT_SECRET, IntToStr(Qry.FieldByName('id').AsInteger));

        Res.ContentType('application/json');
        Res.Send('{"token":"' + Token + '","name":"' +
            Qry.FieldByName('name').AsString + '"}');
      finally
        Qry.Free;
        ReleaseConnection(Conn);
      end;
end;

procedure RegisterAuthRoutes;
begin
    THorse.Post('/auth/login', PostLogin);
end;

end.
