program OwnerTest;
{ Turbo Vision style: a group owns views; a view reads its owner while
  the owner's method is running. }
type
   PView = ^TView;
   PGroup = ^TGroup;
   TView = object
      Owner: PGroup;
      Next: PView;
      X: Integer;
      constructor Init(AX: Integer);
      procedure Draw; virtual;
      destructor Done; virtual;
   end;
   TGroup = object(TView)
      First: PView;
      Offset: Integer;
      constructor Init(AX: Integer);
      procedure Insert(P: PView; Me: PGroup);
      procedure Draw; virtual;
   end;
   PButton = ^TButton;
   TButton = object(TView)
      procedure Draw; virtual;
   end;

constructor TView.Init(AX: Integer);
   begin
      Owner := nil;
      Next := nil;
      X := AX;
   end;

procedure TView.Draw;
   begin
      WriteLn('view ', X);
   end;

destructor TView.Done;
   begin
   end;

constructor TGroup.Init(AX: Integer);
   begin
      TView.Init(AX);
      First := nil;
      Offset := 100;
   end;

procedure TGroup.Insert(P: PView; Me: PGroup);
   begin
      P^.Owner := Me;
      P^.Next := First;
      First := P;
   end;

procedure TGroup.Draw;
   var
      P: PView;
   begin
      P := First;
      while P <> nil do begin
         P^.Draw;
         P := P^.Next;
      end;
   end;

procedure TButton.Draw;
   begin
      WriteLn('button ', X + Owner^.Offset);
   end;

var
   G: PGroup;
begin
   G := New(PGroup, Init(1));
   G^.Insert(New(PButton, Init(2)), G);
   G^.Insert(New(PView, Init(3)), G);
   G^.Draw;
end.
