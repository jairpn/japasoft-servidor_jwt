{$MODE DELPHI}{$H+}
unit uUsers;

interface

uses
    Horse;

procedure RegisterUserRoutes;

implementation

uses
    SysUtils,
    sqldb,
    pqconnection,
    uJWTMiddleware,
    uDatabase;

// GET /users
procedure GetUsers(Req: THorseRequest; Res: THorseResponse);
var
    Conn: TPQConnection;
    Qry: TSQLQuery;
    JSON: string;
    First: boolean;
begin
    if not RequireAuth(Req, Res) then Exit;

    Conn := GetConnection;
    Qry := TSQLQuery.Create(nil);
      try
        Qry.DataBase := Conn;
        Qry.SQL.Text := 'SELECT id, name, email FROM users ORDER BY id';
        Qry.Open;

        JSON := '[';
        First := True;
        while not Qry.EOF do
          begin
            if not First then JSON := JSON + ',';
            JSON := JSON + Format('{"id":%d,"name":"%s","email":"%s"}',
                [Qry.FieldByName('id').AsInteger, Qry.FieldByName('name').AsString,
                Qry.FieldByName('email').AsString]);
            First := False;
            Qry.Next;
          end;
        JSON := JSON + ']';

        Res.ContentType('application/json');
        Res.Send(JSON);
      finally
        Qry.Free;
        ReleaseConnection(Conn);
      end;
end;

// GET /users/:id
procedure GetUserById(Req: THorseRequest; Res: THorseResponse);
var
    Conn: TPQConnection;
    Qry: TSQLQuery;
    ReqId: integer;
begin
    if not RequireAuth(Req, Res) then Exit;

      try
        ReqId := StrToInt(Req.Params['id']);
      except
        Res.Status(400);
        Res.ContentType('application/json');
        Res.Send('{"error":"ID invalido"}');
        Exit;
      end;

    Conn := GetConnection;
    Qry := TSQLQuery.Create(nil);
      try
        Qry.DataBase := Conn;
        Qry.SQL.Text := 'SELECT id, name, email FROM users WHERE id = :id';
        Qry.ParamByName('id').AsInteger := ReqId;
        Qry.Open;

        if Qry.EOF then
          begin
            Res.Status(404);
            Res.ContentType('application/json');
            Res.Send('{"error":"Usuario nao encontrado"}');
          end
        else
          begin
            Res.ContentType('application/json');
            Res.Send(Format('{"id":%d,"name":"%s","email":"%s"}',
                [Qry.FieldByName('id').AsInteger, Qry.FieldByName('name').AsString,
                Qry.FieldByName('email').AsString]));
          end;
      finally
        Qry.Free;
        ReleaseConnection(Conn);
      end;
end;

// POST /users
procedure CreateUser(Req: THorseRequest; Res: THorseResponse);
var
    Conn: TPQConnection;
    Qry: TSQLQuery;
    Body: string;
begin
    if not RequireAuth(Req, Res) then Exit;

    Body := Req.Body;
    if Body = '' then
      begin
        Res.Status(400);
        Res.ContentType('application/json');
        Res.Send('{"error":"Body nao pode ser vazio"}');
        Exit;
      end;

    Conn := GetConnection;
    Qry := TSQLQuery.Create(nil);
      try
        Qry.DataBase := Conn;
        Qry.SQL.Text :=
            'INSERT INTO users (name, email, password) ' +
            'VALUES (:name, :email, :password) RETURNING id';
        Qry.ParamByName('name').AsString := 'Novo Usuario';
        Qry.ParamByName('email').AsString := 'novo@email.com';
        Qry.ParamByName('password').AsString := '123456';
        Qry.Open;

        Res.Status(201);
        Res.ContentType('application/json');
        Res.Send(Format('{"message":"Usuario criado","id":%d}',
            [Qry.FieldByName('id').AsInteger]));
      finally
        Qry.Free;
        ReleaseConnection(Conn);
      end;
end;

// DELETE /users/:id
procedure DeleteUser(Req: THorseRequest; Res: THorseResponse);
var
    Conn: TPQConnection;
    Qry: TSQLQuery;
    ReqId: integer;
begin
    if not RequireAuth(Req, Res) then Exit;

      try
        ReqId := StrToInt(Req.Params['id']);
      except
        Res.Status(400);
        Res.ContentType('application/json');
        Res.Send('{"error":"ID invalido"}');
        Exit;
      end;

    Conn := GetConnection;
    Qry := TSQLQuery.Create(nil);
      try
        Qry.DataBase := Conn;
        Qry.SQL.Text := 'DELETE FROM users WHERE id = :id';
        Qry.ParamByName('id').AsInteger := ReqId;
        Qry.ExecSQL;

        Res.ContentType('application/json');
        Res.Send(Format('{"message":"Usuario %d removido"}', [ReqId]));
      finally
        Qry.Free;
        ReleaseConnection(Conn);
      end;
end;

procedure RegisterUserRoutes;
begin
    THorse.Get('/users', GetUsers);
    THorse.Get('/users/:id', GetUserById);
    THorse.Post('/users', CreateUser);
    THorse.Delete('/users/:id', DeleteUser);
end;

end.
