program ViewHigh;
{ High, Low and SizeOf of an untyped parameter seen as an array type, and
  High and Low of one seen as a subrange type (its bounds, not its host
  type's). }
type
   TWords = array[1..4] of Word;
   TColor = (Red, Green, Blue);
   TIdx = 1..10;
   TLetter = 'a'..'f';
   TWarm = Red..Green;

procedure Show(var Data);
   begin
      WriteLn(Low(TWords(Data)), ' ', High(TWords(Data)), ' ', SizeOf(TWords(Data)));
      WriteLn(Low(TIdx(Data)), ' ', High(TIdx(Data)));
      WriteLn(Low(TLetter(Data)), ' ', High(TLetter(Data)));
      WriteLn(Ord(Low(TWarm(Data))), ' ', Ord(High(TWarm(Data))));
   end;

var
   W: TWords;
begin
   Show(W);
end.
