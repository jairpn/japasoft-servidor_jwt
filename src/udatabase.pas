{$MODE DELPHI}{$H+}
unit uDatabase;

interface

uses
    sqldb, pqconnection;

function GetConnection: TPQConnection;
procedure ReleaseConnection(AConn: TPQConnection);

implementation

function GetConnection: TPQConnection;
var
    Conn: TPQConnection;
    Trans: TSQLTransaction;
begin
    Conn := TPQConnection.Create(nil);
    Conn.HostName := 'localhost';
    Conn.DatabaseName := 'api_horse_db';
    Conn.UserName := 'postgres';
    Conn.Password := 'japa0101';
    Conn.Params.Values['port'] := '5432';

    Trans := TSQLTransaction.Create(Conn);
    Trans.DataBase := Conn;

    Conn.Connected := True;
    Trans.StartTransaction;

    Result := Conn;
end;

procedure ReleaseConnection(AConn: TPQConnection);
begin
    if Assigned(AConn) then
      begin
        if Assigned(AConn.Transaction) then
            AConn.Transaction.Commit;
        AConn.Connected := False;
        AConn.Free;
      end;
end;

end.
