program ViewHigh;
{ High, Low and SizeOf of an untyped parameter seen as an array type. }
type
   TWords = array[1..4] of Word;

procedure Show(var Data);
   begin
      WriteLn(Low(TWords(Data)), ' ', High(TWords(Data)), ' ', SizeOf(TWords(Data)));
   end;

var
   W: TWords;
begin
   Show(W);
end.
