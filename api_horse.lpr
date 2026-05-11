{$MODE DELPHI}{$H+}
program api_horse;

uses
    //  cthreads,
    Horse,
    SysUtils,
    sqldb,
    pqconnection,
    uUsers,
    uAuth,
    uDatabase;

    procedure LogMiddleware(Req: THorseRequest; Res: THorseResponse; Next: TNextProc);
    begin
        WriteLn('[REQUEST] ' + Req.PathInfo);
        Next;
    end;

    procedure GetPing(Req: THorseRequest; Res: THorseResponse);
    begin
        Res.ContentType('application/json');
        Res.Send('{"status":"ok","message":"pong"}');
    end;

begin
    THorse.Use(LogMiddleware);

    THorse.Get('/ping', GetPing);

    RegisterAuthRoutes;
    RegisterUserRoutes;

    WriteLn('Servidor rodando em http://localhost:9000');
    WriteLn('Use CTRL+C para fechar o servidor');
    THorse.Listen(9000);
end.
