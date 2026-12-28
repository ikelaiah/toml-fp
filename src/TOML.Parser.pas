{ TOML Parser unit that handles parsing of TOML format data.
  This unit implements a lexer and parser for the TOML format specification.
  
  The parser follows the TOML v1.1.0 specification and supports all TOML data types:
  - Basic key/value pairs with string, integer, float, boolean, and datetime values
  - Tables and inline tables for structured data
  - Arrays of any valid TOML type
  - Basic strings and literal strings with proper escaping
  - Numbers in decimal, hexadecimal, octal, and binary formats
  - Dates and times in RFC 3339 format
  
  The parsing process is done in two stages:
  1. Lexical analysis (TTOMLLexer) - converts input text into tokens
  2. Syntactic analysis (TTOMLParser) - converts tokens into TOML data structures
}
unit TOML.Parser;

{$mode objfpc}{$H+}{$J-}

interface

uses
  SysUtils, Classes, TOML.Types, Generics.Collections, TypInfo, DateUtils, Math;

type
  { Token types used during lexical analysis
    Each token represents a meaningful unit in the TOML syntax }
  TTokenType = (
    ttEOF,        // End of file marker
    ttString,     // String literal (basic or literal)
    ttInteger,    // Integer number (decimal, hex, octal, binary)
    ttFloat,      // Floating point number (with optional exponent)
    ttBoolean,    // Boolean value (true/false)
    ttDateTime,   // Date/time value (RFC 3339)
    ttEqual,      // Equal sign (=)
    ttDot,        // Dot for nested keys (.)
    ttComma,      // Comma separator (,)
    ttLBracket,   // Left bracket ([)
    ttRBracket,   // Right bracket (])
    ttLBrace,     // Left brace ({)
    ttRBrace,     // Right brace (})
    ttNewLine,    // Line break
    ttWhitespace, // Whitespace characters
    ttComment,    // Comment (# or ##)
    ttIdentifier  // Key identifier
  );

  { Token record that stores lexical token information }
  TToken = record
    TokenType: TTokenType;  // Type of the token
    Value: string;          // String value of the token
    Line: Integer;          // Line number (1-based)
    Column: Integer;        // Column number (1-based)
    SpaceBefore: Boolean;   // Whitespace or a comment preceded the token
  end;

  { Key-Value pair type for TOML tables (alias of the TOML.Types type) }
  TTOMLKeyValuePair = TOML.Types.TTOMLKeyValuePair;

  { How a table or array came to exist; decides whether later syntax may
    extend or redefine it }
  TTOMLNodeState = (
    tnsImplicit,    // Created as an intermediate component of a [header] path
    tnsExplicit,    // Defined by a [table] or [[array]] header
    tnsDotted,      // Created by a dotted key-value pair
    tnsInline,      // Inline table; immutable once parsed
    tnsStaticArray, // Array value; cannot be extended by headers
    tnsTableArray   // Array of tables created by [[header]]
  );

  TTOMLNodeInfo = record
    State: TTOMLNodeState;
    Section: Integer;  // Section that created a dotted table
  end;

  TTOMLNodeInfoMap = specialize TDictionary<TObject, TTOMLNodeInfo>;

  { Lexer class that performs lexical analysis of TOML input
    Converts raw TOML text into a sequence of tokens }
  TTOMLLexer = class
  private
    FInput: string;      // Input string to tokenize
    FPosition: Integer;  // Current position in input
    FLine: Integer;      // Current line number (1-based)
    FColumn: Integer;    // Current column number (1-based)
    FKeyMode: Boolean;   // Whether the next token is part of a key
    
    { Checks if we've reached the end of input
      @returns True if at end, False otherwise }
    function IsAtEnd: Boolean;
    
    { Peeks at current character without advancing position
      @returns Current character or #0 if at end }
    function Peek: Char;
    
    { Peeks at next character without advancing position
      @returns Next character or #0 if at end }
    function PeekNext: Char;
    
    { Advances position and returns current character
      @returns Current character or #0 if at end }
    function Advance: Char;
    
    { Skips whitespace and comments in the input }
    procedure SkipWhitespace;
    
    { Scans a string token (basic or literal)
      @returns The scanned string token
      @raises ETOMLParserException if string is malformed }
    function ScanString: TToken;
    
    { Scans a number token (integer or float)
      @returns The scanned number token
      @raises ETOMLParserException if number is malformed }
    function ScanNumber: TToken;
    
    { Scans an identifier token
      @returns The scanned identifier token }
    function ScanIdentifier: TToken;

    { Scans a bare key without applying value-number or datetime rules }
    function ScanBareKey: TToken;
    
    { Scans a datetime token
      @returns The scanned datetime token
      @raises ETOMLParserException if datetime is malformed }
    function ScanDateTime: TToken;
    
    { Character classification helper functions }
    
    { Checks if character is a digit (0-9)
      @param C Character to check
      @returns True if digit, False otherwise }
    function IsDigit(C: Char): Boolean;
    
    { Checks if character is alphabetic (a-z, A-Z)
      @param C Character to check
      @returns True if alphabetic, False otherwise }
    function IsAlpha(C: Char): Boolean;
    
    { Checks if character is alphanumeric (a-z, A-Z, 0-9)
      @param C Character to check
      @returns True if alphanumeric, False otherwise }
    function IsAlphaNumeric(C: Char): Boolean;
  public
    { Creates a new lexer instance
      @param AInput The TOML input string to tokenize }
    constructor Create(const AInput: string);
    
    { Gets the next token from input
      @returns The next token
      @raises ETOMLParserException if invalid input encountered }
    function NextToken: TToken;

    { Selects TOML key tokenization for the next token. }
    property KeyMode: Boolean read FKeyMode write FKeyMode;
  end;

  { Parser class that performs syntactic analysis of TOML input
    Converts tokens into TOML data structures }
  TTOMLParser = class
  private
    FLexer: TTOMLLexer;           // Lexer instance
    FCurrentToken: TToken;         // Current token being processed
    FPeekedToken: TToken;         // Next token (if peeked)
    FHasPeeked: Boolean;          // Whether we have a peeked token
    FNodeInfo: TTOMLNodeInfoMap;  // Definition state of every parsed table/array
    FSectionId: Integer;          // Id of the table section being parsed
    FRootTable: TTOMLTable;       // Table being built by Parse

    { Records how a table or array was defined }
    procedure SetNodeState(ANode: TTOMLValue; AState: TTOMLNodeState;
      ASection: Integer = 0);

    { Resolves the table that a [header] or [[header]] path refers to,
      creating it when needed and rejecting redefinitions
      @param APath Key components of the header
      @param AIsArrayOfTables True for [[header]]
      @returns The table that following key-value pairs belong to }
    function OpenTable(APath: TStringList; AIsArrayOfTables: Boolean): TTOMLTable;

    { Advances to next token }
    procedure Advance;
    
    { Peeks at next token without advancing
      @returns The next token }
    function Peek: TToken;
    
    { Skips newline tokens, lexing the following token in the given key mode
      @param AKeyMode True when the token after the newlines may be a key }
    procedure SkipNewLines(AKeyMode: Boolean);

    { Checks if current token matches expected type
      @param TokenType Expected token type
      @returns True and advances if matches, False otherwise }
    function Match(TokenType: TTokenType): Boolean;
    
    { Expects current token to be of specific type
      @param TokenType Expected token type
      @raises ETOMLParserException if token doesn't match }
    procedure Expect(TokenType: TTokenType);
    
    { Parsing methods for different TOML constructs }
    
    { Parses a TOML value
      @returns The parsed value
      @raises ETOMLParserException on parse error }
    function ParseValue: TTOMLValue;
    
    { Parses a string value
      @returns The parsed string value
      @raises ETOMLParserException on parse error }
    function ParseString: TTOMLString;
    
    { Parses a number value (integer or float)
      @returns The parsed number value
      @raises ETOMLParserException on parse error }
    function ParseNumber: TTOMLValue;
    
    { Parses a boolean value
      @returns The parsed boolean value
      @raises ETOMLParserException on parse error }
    function ParseBoolean: TTOMLBoolean;
    
    { Parses a datetime value
      @returns The parsed datetime value
      @raises ETOMLParserException on parse error }
    function ParseDateTime: TTOMLDateTime;
    
    { Parses an array value
      @returns The parsed array value
      @raises ETOMLParserException on parse error }
    function ParseArray: TTOMLArray;
    
    { Parses an inline table value
      @returns The parsed table value
      @raises ETOMLParserException on parse error }
    function ParseInlineTable: TTOMLTable;
    
    { Parses a key (bare or quoted)
      @returns The parsed key string
      @raises ETOMLParserException on parse error }
    function ParseKey: string;
    
    { Parses a key-value pair
      @returns The parsed key-value pair
      @raises ETOMLParserException on parse error }
    function ParseKeyValue: TTOMLKeyValuePair;

    { Adds a parsed key path to a table, creating implicit tables for dotted keys. }
    procedure AddKeyValue(ATable: TTOMLTable; const AEncodedKey: string;
      AValue: TTOMLValue; ASection, ALine: Integer);
  public
    { Creates a new parser instance
      @param AInput The TOML input string to parse }
    constructor Create(const AInput: string);
    destructor Destroy; override;
    
    { Parses the input and returns a TOML table
      @returns The parsed TOML table
      @raises ETOMLParserException on parse error }
    function Parse: TTOMLTable;
  end;

{ Helper functions }

{ Parses a TOML string into a table
  @param ATOML The TOML string to parse
  @returns The parsed TOML table
  @raises ETOMLParserException on parse error }
function ParseTOMLString(const ATOML: string): TTOMLTable;

{ Parses a TOML file into a table
  @param AFileName The file to parse
  @returns The parsed TOML table
  @raises ETOMLParserException on parse error
  @raises EFileStreamError if file cannot be opened }
function ParseTOMLFile(const AFileName: string): TTOMLTable;

implementation

{ Helper functions }

function ParseTOMLString(const ATOML: string): TTOMLTable;
var
  Parser: TTOMLParser;
begin
  Parser := TTOMLParser.Create(ATOML);
  try
    Result := Parser.Parse;
  finally
    Parser.Free;
  end;
end;

function ParseTOMLFile(const AFileName: string): TTOMLTable;
var
  FileStream: TFileStream;
  StringStream: TStringStream;
begin
  FileStream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyWrite);
  try
    StringStream := TStringStream.Create('');
    try
      StringStream.CopyFrom(FileStream, 0);
      Result := ParseTOMLString(StringStream.DataString);
    finally
      StringStream.Free;
    end;
  finally
    FileStream.Free;
  end;
end;

function IsValueTerminator(C: Char): Boolean;
begin
  Result := C in [#0, ' ', #9, #10, #13, '#', ',', ']', '}'];
end;

{ Returns the 1-based index of the first byte that is not part of well-formed
  UTF-8 (overlong forms, surrogates and values above U+10FFFF are rejected),
  or 0 when the whole string is valid }
function FirstInvalidUTF8Byte(const S: string): Integer;
var
  i, j, Extra: Integer;
  B, B1: Byte;
begin
  i := 1;
  while i <= Length(S) do
  begin
    B := Ord(S[i]);
    if B < $80 then
    begin
      Inc(i);
      Continue;
    end;

    if (B >= $C2) and (B <= $DF) then
      Extra := 1
    else if (B >= $E0) and (B <= $EF) then
      Extra := 2
    else if (B >= $F0) and (B <= $F4) then
      Extra := 3
    else
      Exit(i);

    if i + Extra > Length(S) then
      Exit(i);

    // The second byte has tighter limits for some lead bytes.
    B1 := Ord(S[i + 1]);
    if (B1 and $C0) <> $80 then
      Exit(i);
    if ((B = $E0) and (B1 < $A0)) or   // overlong
       ((B = $ED) and (B1 > $9F)) or   // surrogates
       ((B = $F0) and (B1 < $90)) or   // overlong
       ((B = $F4) and (B1 > $8F)) then // above U+10FFFF
      Exit(i);

    for j := 2 to Extra do
      if (Ord(S[i + j]) and $C0) <> $80 then
        Exit(i);
    Inc(i, Extra + 1);
  end;
  Result := 0;
end;

{ TTOMLLexer }

constructor TTOMLLexer.Create(const AInput: string);
var
  BadByte: Integer;
begin
  inherited Create;
  BadByte := FirstInvalidUTF8Byte(AInput);
  if BadByte > 0 then
    raise ETOMLParserException.CreateFmt(
      'Input is not valid UTF-8 at byte %d', [BadByte]);
  FInput := AInput;
  FPosition := 1;
  // Skip a UTF-8 byte order mark.
  if Copy(AInput, 1, 3) = #$EF#$BB#$BF then
    FPosition := 4;
  FLine := 1;
  FColumn := 1;
  FKeyMode := False;
end;

function TTOMLLexer.IsAtEnd: Boolean;
begin
  Result := FPosition > Length(FInput);
end;

function TTOMLLexer.Peek: Char;
begin
  if IsAtEnd then
    Result := #0
  else
    Result := FInput[FPosition];
end;

function TTOMLLexer.PeekNext: Char;
begin
  if FPosition + 1 > Length(FInput) then
    Result := #0
  else
    Result := FInput[FPosition + 1];
end;

function TTOMLLexer.Advance: Char;
begin
  if not IsAtEnd then
  begin
    Result := FInput[FPosition];
    Inc(FPosition);
    Inc(FColumn);
    if Result = #10 then
    begin
      Inc(FLine);
      FColumn := 1;
    end;
  end
  else
    Result := #0;
end;

procedure TTOMLLexer.SkipWhitespace;
begin
  while not IsAtEnd do
  begin
    case Peek of
      ' ', #9: Advance;
      '#': begin
        while (not IsAtEnd) and (Peek <> #10) do
        begin
          if ((Ord(Peek) < 32) and not ((Peek = #9) or
             ((Peek = #13) and (PeekNext = #10)))) or (Ord(Peek) = 127) then
            raise ETOMLParserException.CreateFmt(
              'Control character in comment at line %d, column %d', [FLine, FColumn]);
          Advance;
        end;
      end;
      else
        Break;
    end;
  end;
end;

function TTOMLLexer.IsDigit(C: Char): Boolean;
begin
  Result := C in ['0'..'9'];
end;

function TTOMLLexer.IsAlpha(C: Char): Boolean;
begin
  Result := (C in ['a'..'z']) or (C in ['A'..'Z']) or (C = '_');
end;

function TTOMLLexer.IsAlphaNumeric(C: Char): Boolean;
begin
  Result := IsAlpha(C) or IsDigit(C);
end;

function TTOMLLexer.ScanString: TToken;
var
  IsMultiline: Boolean;
  IsLiteral: Boolean;
  IsClosed: Boolean;
  QuoteChar: Char;
  StartColumn: Integer;
  TempValue: string;
  QuoteRun: Integer;
  i: Integer;
  function HexDigitValue(C: Char): Integer;
  begin
    case C of
      '0'..'9': Result := Ord(C) - Ord('0');
      'A'..'F': Result := Ord(C) - Ord('A') + 10;
      'a'..'f': Result := Ord(C) - Ord('a') + 10;
      else Result := -1;
    end;
  end;

  function CodePointToUTF8(CodePoint: Cardinal): string;
  begin
    if CodePoint <= $7F then
      Result := Chr(CodePoint)
    else if CodePoint <= $7FF then
      Result := Chr($C0 or (CodePoint shr 6)) +
        Chr($80 or (CodePoint and $3F))
    else if CodePoint <= $FFFF then
      Result := Chr($E0 or (CodePoint shr 12)) +
        Chr($80 or ((CodePoint shr 6) and $3F)) +
        Chr($80 or (CodePoint and $3F))
    else
      Result := Chr($F0 or (CodePoint shr 18)) +
        Chr($80 or ((CodePoint shr 12) and $3F)) +
        Chr($80 or ((CodePoint shr 6) and $3F)) +
        Chr($80 or (CodePoint and $3F));
  end;

  function ConsumeUnicodeEscape(DigitCount: Integer): string;
  var
    CodePoint: Cardinal;
    DigitValue: Integer;
    i: Integer;
  begin
    CodePoint := 0;
    for i := 1 to DigitCount do
    begin
      if IsAtEnd then
        raise ETOMLParserException.Create('Unexpected end of input in Unicode escape');

      DigitValue := HexDigitValue(Peek);
      if DigitValue < 0 then
        raise ETOMLParserException.Create('Invalid Unicode escape sequence');

      CodePoint := (CodePoint shl 4) or Cardinal(DigitValue);
      Advance;
    end;

    if (CodePoint > $10FFFF) or ((CodePoint >= $D800) and (CodePoint <= $DFFF)) then
      raise ETOMLParserException.Create('Invalid Unicode code point');

    Result := CodePointToUTF8(CodePoint);
  end;

  function ConsumeMultilineTrimmedWhitespace: Boolean;
  var
    SavePos: Integer;
    SaveLine: Integer;
    SaveColumn: Integer;
    HasNewLine: Boolean;
  begin
    SavePos := FPosition;
    SaveLine := FLine;
    SaveColumn := FColumn;
    HasNewLine := False;

    while not IsAtEnd and (Peek in [' ', #9, #10, #13]) do
    begin
      // A carriage return is only whitespace as part of a CRLF line ending.
      if (Peek = #13) and (PeekNext <> #10) then
        Break;

      if Peek = #13 then
        Advance;
      if Peek = #10 then
        HasNewLine := True;
      Advance;
    end;

    if not HasNewLine then
    begin
      FPosition := SavePos;
      FLine := SaveLine;
      FColumn := SaveColumn;
    end;

    Result := HasNewLine;
  end;
begin
  IsMultiline := False;
  IsLiteral := False;
  IsClosed := False;
  StartColumn := FColumn;
  QuoteChar := Peek;
  IsLiteral := QuoteChar = '''';
  Advance; // Skip opening quote
  
  // Check for multiline string
  if (Peek = QuoteChar) and (PeekNext = QuoteChar) then
  begin
    IsMultiline := True;
    Advance; // Skip second quote
    Advance; // Skip third quote
    // Skip the first newline in multiline strings.
    if (Peek = #10) or ((Peek = #13) and (PeekNext = #10)) then
    begin
      if Peek = #13 then Advance;
      if Peek = #10 then Advance;
    end;
  end;
  
  TempValue := '';
  try
    while not IsAtEnd do
    begin
      if IsMultiline then
      begin
        if Peek = QuoteChar then
        begin
          // A run of 3 to 5 quotes closes the string; any quotes beyond the
          // closing three belong to the content (e.g. """"quoted"""").
          QuoteRun := 0;
          while (FPosition + QuoteRun <= Length(FInput)) and
                (FInput[FPosition + QuoteRun] = QuoteChar) do
            Inc(QuoteRun);
          if QuoteRun > 5 then
            raise ETOMLParserException.Create(
              'Too many consecutive quotes in multiline string');
          if QuoteRun >= 3 then
          begin
            TempValue := TempValue + StringOfChar(QuoteChar, QuoteRun - 3);
            for i := 1 to QuoteRun do
              Advance;
            IsClosed := True;
            Break;
          end;
        end;
      end
      else if Peek = QuoteChar then
      begin
        Advance;
        IsClosed := True;
        Break;
      end;

      if (not IsMultiline) and (Peek in [#10, #13]) then
        raise ETOMLParserException.Create('Newlines are not allowed in single-line strings');

      if (Peek = #13) and (PeekNext <> #10) then
        raise ETOMLParserException.Create('Bare carriage return in string');

      if ((Ord(Peek) < 32) and not ((Peek = #9) or (IsMultiline and (Peek in [#10, #13])))) or
         (Ord(Peek) = 127) then
        raise ETOMLParserException.Create('Unescaped control character in string');
      
      if (not IsLiteral) and (Peek = '\') then
      begin
        Advance; // Skip backslash

        if IsMultiline and ConsumeMultilineTrimmedWhitespace then
          Continue;

        case Peek of
          'b': TempValue := TempValue + #8;
          'n': TempValue := TempValue + #10;
          't': TempValue := TempValue + #9;
          'f': TempValue := TempValue + #12;
          'r': TempValue := TempValue + #13;
          'e': TempValue := TempValue + #27;  // TOML 1.1: escape character
          '\': TempValue := TempValue + '\';
          '"': TempValue := TempValue + '"';
          'x': begin  // TOML 1.1: \xHH, code points U+0000 to U+00FF
            Advance;
            TempValue := TempValue + ConsumeUnicodeEscape(2);
            Continue;
          end;
          'u': begin
            Advance;
            TempValue := TempValue + ConsumeUnicodeEscape(4);
            Continue;
          end;
          'U': begin
            Advance;
            TempValue := TempValue + ConsumeUnicodeEscape(8);
            Continue;
          end;
          else raise ETOMLParserException.Create('Invalid escape sequence');
        end;
        Advance;
      end
      else
        TempValue := TempValue + Advance;
    end;

    if not IsClosed then
      raise ETOMLParserException.Create('Unterminated string');
    
    Result.TokenType := ttString;
    Result.Value := TempValue;
    Result.Line := FLine;
    Result.Column := StartColumn;
  except
    on E: Exception do
    begin
      Result.TokenType := ttString;
      Result.Value := '';
      Result.Line := FLine;
      Result.Column := StartColumn;
      raise;
    end;
  end;
end;

function TTOMLLexer.ScanNumber: TToken;
var
  IsFloat: Boolean;
  StartColumn: Integer;
  TempValue: string;
  Ch: Char;
  RawDigits: string;

  function IsHexDigit(C: Char): Boolean;
  begin
    Result := IsDigit(C) or (C in ['A'..'F', 'a'..'f']);
  end;

  function IsBinDigit(C: Char): Boolean;
  begin
    Result := C in ['0', '1'];
  end;

  function IsOctDigit(C: Char): Boolean;
  begin
    Result := C in ['0'..'7'];
  end;

  function ScanDigitSequence(const ValidDigits: TSysCharSet): string;
  begin
    Result := '';
    while not IsAtEnd and ((Peek in ValidDigits) or (Peek = '_')) do
      Result := Result + Advance;
  end;

  procedure ValidateUnderscores(const Digits, Context: string);
  var
    i: Integer;
  begin
    if Digits = '' then
      raise ETOMLParserException.CreateFmt('Invalid %s: missing digits', [Context]);

    if (Digits[1] = '_') or (Digits[Length(Digits)] = '_') then
      raise ETOMLParserException.CreateFmt('Invalid %s: misplaced underscore', [Context]);

    for i := 2 to Length(Digits) do
      if (Digits[i] = '_') and (Digits[i - 1] = '_') then
        raise ETOMLParserException.CreateFmt('Invalid %s: consecutive underscores', [Context]);
  end;

  function RemoveUnderscores(const S: string): string;
  var
    i: Integer;
  begin
    Result := '';
    for i := 1 to Length(S) do
      if S[i] <> '_' then
        Result := Result + S[i];
  end;
begin
  IsFloat := False;
  StartColumn := FColumn;
  TempValue := '';
  RawDigits := '';
  
  // Handle sign
  if Peek in ['+', '-'] then
    TempValue := TempValue + Advance;
  
  // Check for special float values (inf, nan)
  if (Peek = 'i') then
  begin
    // Check for 'inf'
    TempValue := TempValue + Advance;  // 'i'
    if (Peek = 'n') then
    begin
      TempValue := TempValue + Advance;  // 'n'
      if Peek = 'f' then
      begin
        TempValue := TempValue + Advance;  // 'f'
        Result.TokenType := ttFloat;
        Result.Value := TempValue;
        Result.Line := FLine;
        Result.Column := StartColumn;
        Exit;
      end;
    end;
  end
  else if (Peek = 'n') then
  begin
    // Check for 'nan'
    TempValue := TempValue + Advance;  // 'n'
    if (Peek = 'a') then
    begin
      TempValue := TempValue + Advance;  // 'a'
      if Peek = 'n' then
      begin
        TempValue := TempValue + Advance;  // 'n'
        Result.TokenType := ttFloat;
        Result.Value := TempValue;
        Result.Line := FLine;
        Result.Column := StartColumn;
        Exit;
      end;
    end;
  end;
  
  // Check for hex, octal, or binary
  if (Peek = '0') and not IsAtEnd then
  begin
    Ch := PeekNext;
    if Ch in ['X', 'O', 'B'] then
      raise ETOMLParserException.Create('Integer base prefixes must be lowercase');

    if Ch in ['x', 'o', 'b'] then
    begin
      if TempValue <> '' then
        raise ETOMLParserException.Create('Non-decimal integers cannot have a sign');

      TempValue := TempValue + Advance; // '0'
      TempValue := TempValue + Advance; // 'x', 'o', or 'b'

      case UpCase(Ch) of
        'X': RawDigits := ScanDigitSequence(['0'..'9', 'A'..'F', 'a'..'f']);
        'O': RawDigits := ScanDigitSequence(['0'..'7']);
        'B': RawDigits := ScanDigitSequence(['0', '1']);
      end;

      ValidateUnderscores(RawDigits, 'number');
      TempValue := TempValue + RawDigits;

      if (UpCase(Ch) = 'X') and (Peek in ['.', 'P', 'p']) then
        raise ETOMLParserException.Create('Hexadecimal floating-point values are not supported by TOML');

      Result.TokenType := ttInteger;
      Result.Value := TempValue;
      Result.Line := FLine;
      Result.Column := StartColumn;
      Exit;
    end;
  end;

  // Scan integer part
  RawDigits := ScanDigitSequence(['0'..'9']);
  ValidateUnderscores(RawDigits, 'number');
  TempValue := TempValue + RawDigits;

  if (Length(RemoveUnderscores(RawDigits)) > 1) and (RemoveUnderscores(RawDigits)[1] = '0') then
    raise ETOMLParserException.Create('Leading zeros are not allowed in decimal integers');

  // Check for decimal point
  if (Peek = '.') and IsDigit(PeekNext) then
  begin
    IsFloat := True;
    TempValue := TempValue + Advance; // Add decimal point

    // Scan decimal part
    RawDigits := ScanDigitSequence(['0'..'9']);
    ValidateUnderscores(RawDigits, 'float');
    TempValue := TempValue + RawDigits;
  end;

  // Check for exponent
  if Peek in ['e', 'E'] then
  begin
    IsFloat := True;
    TempValue := TempValue + Advance;

    if Peek in ['+', '-'] then
      TempValue := TempValue + Advance;

    RawDigits := ScanDigitSequence(['0'..'9']);
    ValidateUnderscores(RawDigits, 'exponent');
    TempValue := TempValue + RawDigits;
  end;

  if IsFloat then
    Result.TokenType := ttFloat
  else
    Result.TokenType := ttInteger;

  Result.Value := TempValue;
  Result.Line := FLine;
  Result.Column := StartColumn;
end;

function TTOMLLexer.ScanIdentifier: TToken;
var
  StartColumn: Integer;
begin
  StartColumn := FColumn;
  Result.Value := '';
  
  while not IsAtEnd and (IsAlphaNumeric(Peek) or (Peek = '-')) do
    Result.Value := Result.Value + Advance;
    
  Result.TokenType := ttIdentifier;
  Result.Line := FLine;
  Result.Column := StartColumn;
end;

function TTOMLLexer.ScanBareKey: TToken;
var
  StartColumn: Integer;
begin
  StartColumn := FColumn;
  Result.Value := '';

  while not IsAtEnd and (IsAlphaNumeric(Peek) or (Peek = '-')) do
    Result.Value := Result.Value + Advance;

  if Result.Value = '' then
    raise ETOMLParserException.CreateFmt(
      'Invalid bare key at line %d, column %d', [FLine, StartColumn]);

  Result.TokenType := ttIdentifier;
  Result.Line := FLine;
  Result.Column := StartColumn;
end;

function TTOMLLexer.ScanDateTime: TToken;
var
  StartColumn: Integer;
  HasTime: Boolean;
  HasDate: Boolean;
  TempValue: string;
  TempPos: Integer;
  DateEndPos: Integer;
  DateEndLen: Integer;

  function TempChar(Offset: Integer = 0): Char;
  begin
    if TempPos + Offset > Length(FInput) then
      Result := #0
    else
      Result := FInput[TempPos + Offset];
  end;

  function ConsumeDigits(Count: Integer): Boolean;
  var
    i: Integer;
  begin
    Result := True;
    for i := 1 to Count do
    begin
      if not (TempChar in ['0'..'9']) then
        Exit(False);
      TempValue := TempValue + TempChar;
      Inc(TempPos);
    end;
  end;

  function ConsumeChar(Expected: Char): Boolean;
  begin
    Result := TempChar = Expected;
    if Result then
    begin
      TempValue := TempValue + Expected;
      Inc(TempPos);
    end;
  end;

  function ParseTimePart: Boolean;
  begin
    Result := ConsumeDigits(2) and ConsumeChar(':') and ConsumeDigits(2);
    if not Result then
      Exit;

    // TOML 1.1: seconds (and therefore the fraction) are optional.
    if not ConsumeChar(':') then
      Exit;
    if not ConsumeDigits(2) then
      Exit(False);

    if TempChar = '.' then
    begin
      TempValue := TempValue + '.';
      Inc(TempPos);
      if not (TempChar in ['0'..'9']) then
        Exit(False);
      while TempChar in ['0'..'9'] do
      begin
        TempValue := TempValue + TempChar;
        Inc(TempPos);
      end;
    end;
  end;

  function ParseTimezonePart: Boolean;
  var
    SavePos: Integer;
    SaveLen: Integer;
  begin
    SavePos := TempPos;
    SaveLen := Length(TempValue);
    Result := False;
    if TempChar in ['Z', 'z'] then
    begin
      TempValue := TempValue + TempChar;
      Inc(TempPos);
      Exit(True);
    end;

    if not (TempChar in ['+', '-']) then
      Exit(False);

    TempValue := TempValue + TempChar;
    Inc(TempPos);
    Result := ConsumeDigits(2) and ConsumeChar(':') and ConsumeDigits(2);
    if not Result then
    begin
      TempPos := SavePos;
      SetLength(TempValue, SaveLen);
    end;
  end;
begin
  StartColumn := FColumn;
  TempValue := '';
  HasDate := False;
  HasTime := False;

  TempPos := FPosition;

  if ConsumeDigits(4) and ConsumeChar('-') and ConsumeDigits(2) and
     ConsumeChar('-') and ConsumeDigits(2) then
  begin
    HasDate := True;

    if TempChar in ['T', 't', ' '] then
    begin
      // Remember the end of the date so a trailing space (e.g. before a
      // comment) leaves a plain local date intact.
      DateEndPos := TempPos;
      DateEndLen := Length(TempValue);
      TempValue := TempValue + TempChar;
      Inc(TempPos);
      HasTime := ParseTimePart;
      if not HasTime then
      begin
        TempPos := DateEndPos;
        SetLength(TempValue, DateEndLen);
      end;
    end;

    if HasTime and (TempChar in ['Z', 'z', '+', '-']) then
      ParseTimezonePart;
  end
  else
  begin
    TempValue := '';
    TempPos := FPosition;
  end;

  if not HasDate then
  begin
    TempValue := '';
    TempPos := FPosition;
    HasTime := ParseTimePart;
  end;

  if (HasDate or HasTime) and IsValueTerminator(TempChar) then
  begin
    while FPosition < TempPos do
      Advance;
    Result.TokenType := ttDateTime;
  end
  else
    Result.TokenType := ttInteger;

  Result.Value := TempValue;
  Result.Line := FLine;
  Result.Column := StartColumn;
end;

function TTOMLLexer.NextToken: TToken;
var
  SavePos: Integer;
  SaveLine: Integer;
  SaveCol: Integer;
  StartPos: Integer;
  HadSpace: Boolean;
begin
  StartPos := FPosition;
  SkipWhitespace;
  HadSpace := FPosition > StartPos;

  if IsAtEnd then
  begin
    Result.TokenType := ttEOF;
    Result.Value := '';
    Result.Line := FLine;
    Result.Column := FColumn;
    Result.SpaceBefore := HadSpace;
    Exit;
  end;
  
  case Peek of
    '=': begin
      Advance;
      Result.TokenType := ttEqual;
      Result.Value := '=';
    end;
    '.': begin
      Advance;
      Result.TokenType := ttDot;
      Result.Value := '.';
    end;
    ',': begin
      Advance;
      Result.TokenType := ttComma;
      Result.Value := ',';
    end;
    '[': begin
      Advance;
      Result.TokenType := ttLBracket;
      Result.Value := '[';
    end;
    ']': begin
      Advance;
      Result.TokenType := ttRBracket;
      Result.Value := ']';
    end;
    '{': begin
      Advance;
      Result.TokenType := ttLBrace;
      Result.Value := '{';
    end;
    '}': begin
      Advance;
      Result.TokenType := ttRBrace;
      Result.Value := '}';
    end;
    #10, #13: begin
      if Peek = #13 then
      begin
        if PeekNext <> #10 then
          raise ETOMLParserException.CreateFmt(
            'Bare carriage return at line %d, column %d', [FLine, FColumn]);
        Advance; // Skip CR in CRLF
      end;
      Advance;
      Result.TokenType := ttNewLine;
      Result.Value := #10;
    end;
    '"', '''':
      begin
        if FKeyMode and (PeekNext = Peek) and
           (FPosition + 2 <= Length(FInput)) and
           (FInput[FPosition + 2] = Peek) then
          raise ETOMLParserException.CreateFmt(
            'Multiline strings are not allowed in keys at line %d, column %d',
            [FLine, FColumn]);
        Result := ScanString;
      end;
    '0'..'9': begin
      if FKeyMode then
        Result := ScanBareKey
      else
      begin
        // Save current position
        SavePos := FPosition;
        SaveLine := FLine;
        SaveCol := FColumn;

        // Try to scan as DateTime first
        Result := ScanDateTime;

        // If not a DateTime, restore position and try as number
        if Result.TokenType <> ttDateTime then
        begin
          FPosition := SavePos;
          FLine := SaveLine;
          FColumn := SaveCol;
          Result := ScanNumber;
        end;
      end;
    end;
    '+', '-':
      if FKeyMode then
      begin
        if Peek <> '-' then
          raise ETOMLParserException.CreateFmt(
            'Unexpected character in bare key: %s at line %d, column %d',
            [Peek, FLine, FColumn]);
        Result := ScanBareKey;
      end
      else
        Result := ScanNumber;
    else
      if IsAlpha(Peek) then
      begin
        if FKeyMode then
          Result := ScanBareKey
        else
        begin
          // Save current position
          SavePos := FPosition;
          SaveLine := FLine;
          SaveCol := FColumn;

          Result := ScanIdentifier;

          // Check if it's a special float value
          if (Result.Value = 'inf') or (Result.Value = 'nan') then
            Result.TokenType := ttFloat;
        end;
      end
      else
        raise ETOMLParserException.CreateFmt('Unexpected character: %s at line %d, column %d',
          [Peek, FLine, FColumn]);
  end;
  
  Result.Line := FLine;
  Result.Column := FColumn;
  Result.SpaceBefore := HadSpace;
end;

{ TTOMLParser }

constructor TTOMLParser.Create(const AInput: string);
begin
  inherited Create;
  FLexer := TTOMLLexer.Create(AInput);
  FLexer.KeyMode := True;
  FHasPeeked := False;
  FNodeInfo := TTOMLNodeInfoMap.Create;
  Advance;
end;

destructor TTOMLParser.Destroy;
begin
  FNodeInfo.Free;
  FLexer.Free;
  inherited;
end;

procedure TTOMLParser.Advance;
begin
  if FHasPeeked then
  begin
    FCurrentToken := FPeekedToken;
    FHasPeeked := False;
  end
  else
    FCurrentToken := FLexer.NextToken;
end;

function TTOMLParser.Peek: TToken;
begin
  if not FHasPeeked then
  begin
    FPeekedToken := FLexer.NextToken;
    FHasPeeked := True;
  end;
  Result := FPeekedToken;
end;

function TTOMLParser.Match(TokenType: TTokenType): Boolean;
begin
  if FCurrentToken.TokenType = TokenType then
  begin
    Advance;
    Result := True;
  end
  else
    Result := False;
end;

procedure TTOMLParser.Expect(TokenType: TTokenType);
begin
  if FCurrentToken.TokenType <> TokenType then
    raise ETOMLParserException.CreateFmt('Expected token type %s but got %s at line %d, column %d',
      [GetEnumName(TypeInfo(TTokenType), Ord(TokenType)),
       GetEnumName(TypeInfo(TTokenType), Ord(FCurrentToken.TokenType)),
       FCurrentToken.Line, FCurrentToken.Column]);
  Advance;
end;

function TTOMLParser.ParseValue: TTOMLValue;
begin
  case FCurrentToken.TokenType of
    ttString: Result := ParseString;
    ttDateTime: begin
      try
        Result := ParseDateTime;
      except
        on E: ETOMLParserException do
          raise;
        on E: Exception do
          raise ETOMLParserException.CreateFmt('Error parsing DateTime: %s at line %d, column %d',
            [E.Message, FCurrentToken.Line, FCurrentToken.Column]);
      end;
    end;
    ttInteger, ttFloat: Result := ParseNumber;
    ttIdentifier:
      if (FCurrentToken.Value = 'true') or (FCurrentToken.Value = 'false') then
        Result := ParseBoolean
      else
        raise ETOMLParserException.CreateFmt('Unexpected identifier: %s at line %d, column %d',
          [FCurrentToken.Value, FCurrentToken.Line, FCurrentToken.Column]);
    ttLBracket: Result := ParseArray;
    ttLBrace: Result := ParseInlineTable;
    else
      raise ETOMLParserException.CreateFmt('Unexpected token type: %s at line %d, column %d',
        [GetEnumName(TypeInfo(TTokenType), Ord(FCurrentToken.TokenType)),
         FCurrentToken.Line, FCurrentToken.Column]);
  end;
end;

function TTOMLParser.ParseString: TTOMLString;
var
  Value: string;
begin
  Value := FCurrentToken.Value;
  Advance;
  Result := TTOMLString.Create(Value);
end;

function TTOMLParser.ParseNumber: TTOMLValue;
var
  Value: string;
  Code: Integer;
  IntValue: Int64;
  FloatValue: Double;
  IsNegative: Boolean;
  BaseValue: string;
  i: Integer;
  IsFloat: Boolean;
begin
  Value := FCurrentToken.Value;
  IsFloat := FCurrentToken.TokenType = ttFloat;
  IntValue := 0;
  FloatValue := 0.0;
  
  // Handle special float values
  if IsFloat then
  begin
    // Remove underscores from the value
    i := 1;
    while i <= Length(Value) do
    begin
      if Value[i] = '_' then
        Delete(Value, i, 1)
      else
        Inc(i);
    end;
    
    // Check for special values
    if SameText(Value, 'inf') or SameText(Value, '+inf') then
      FloatValue := 1.0/0.0  // Creates positive infinity
    else if SameText(Value, '-inf') then
      FloatValue := -1.0/0.0  // Creates negative infinity
    else if SameText(Value, 'nan') or SameText(Value, '+nan') or SameText(Value, '-nan') then
      FloatValue := 0.0/0.0  // Creates NaN
    else
    begin
      Val(Value, FloatValue, Code);
      if Code <> 0 then
        raise ETOMLParserException.CreateFmt('Invalid float value: %s at line %d, column %d',
          [Value, FCurrentToken.Line, FCurrentToken.Column]);
    end;
  end
  else // Integer handling
  begin
    // Remove underscores from the value
    i := 1;
    while i <= Length(Value) do
    begin
      if Value[i] = '_' then
        Delete(Value, i, 1)
      else
        Inc(i);
    end;
    
    IsNegative := (Value <> '') and (Value[1] = '-');
    if IsNegative then
      Delete(Value, 1, 1);
      
    if (Length(Value) >= 2) and (Value[1] = '0') then
    begin
      case UpCase(Value[2]) of
        'X': begin // Hex
          BaseValue := '$' + Copy(Value, 3, Length(Value));
          Val(BaseValue, IntValue, Code);
        end;
        'O': begin // Octal
          BaseValue := '&' + Copy(Value, 3, Length(Value));
          Val(BaseValue, IntValue, Code);
        end;
        'B': begin // Binary
          BaseValue := '%' + Copy(Value, 3, Length(Value));
          Val(BaseValue, IntValue, Code);
        end;
        else begin // Decimal
          Val(Value, IntValue, Code);
        end;
      end;
    end
    else
      Val(Value, IntValue, Code);

    // Val reads the other bases as 64-bit patterns, so a value above
    // High(Int64) comes back negative. The sign is already stripped here.
    if (Code = 0) and (IntValue < 0) then
      Code := 1;

    // Negate decimals by re-parsing with the sign so that -9223372036854775808
    // (which has no positive Int64 counterpart) is accepted.
    if (Code <> 0) and IsNegative and (Value <> '') and (Value[1] in ['0'..'9']) then
      Val('-' + Value, IntValue, Code)
    else if (Code = 0) and IsNegative then
      IntValue := -IntValue;

    if Code <> 0 then
      raise ETOMLParserException.CreateFmt('Invalid integer value: %s at line %d, column %d',
        [Value, FCurrentToken.Line, FCurrentToken.Column]);
  end;
  
  Advance;
  if IsFloat then
    Result := TTOMLFloat.Create(FloatValue)
  else
    Result := TTOMLInteger.Create(IntValue);
end;

function TTOMLParser.ParseBoolean: TTOMLBoolean;
var
  Value: Boolean;
begin
  Value := FCurrentToken.Value = 'true';
  Advance;
  Result := TTOMLBoolean.Create(Value);
end;

function TTOMLParser.ParseDateTime: TTOMLDateTime;
var
  DateStr: string;
  Year, Month, Day, Hour, Minute, Second: Word;
  MilliSecond: Word;
  P: Integer;
  FracStr: string;
  DT: TDateTime;
  HasDate, HasTime: Boolean;
  HasOffset: Boolean;
  DateTimeKind: TTOMLDateTimeKind;
  OffsetHour, OffsetMinute: Integer;
begin
  if FCurrentToken.TokenType <> ttDateTime then
    raise ETOMLParserException.CreateFmt('Expected DateTime but got %s at line %d, column %d',
      [GetEnumName(TypeInfo(TTokenType), Ord(FCurrentToken.TokenType)),
       FCurrentToken.Line, FCurrentToken.Column]);

  DateStr := FCurrentToken.Value;
  HasDate := False;
  HasTime := False;
  HasOffset := False;
  
  try
    // Initialize all components to 0
    Year := 0;
    Month := 0;
    Day := 0;
    Hour := 0;
    Minute := 0;
    Second := 0;
    MilliSecond := 0;
    
    P := 1;
    
    // Try to parse date part (YYYY-MM-DD)
    if (Length(DateStr) >= 10) and (DateStr[5] = '-') and (DateStr[8] = '-') then
    begin
      Year := StrToInt(Copy(DateStr, 1, 4));
      Month := StrToInt(Copy(DateStr, 6, 2));
      Day := StrToInt(Copy(DateStr, 9, 2));
      HasDate := True;
      P := 11;
    end;
    
    // Try to parse time part (HH:MM[:SS[.fraction]]); seconds are optional in TOML 1.1
    if (P <= Length(DateStr)) and (((DateStr[P] in ['T', 't', ' '])) or not HasDate) then
    begin
      if HasDate and (DateStr[P] in ['T', 't', ' ']) then
        Inc(P);

      if (P + 4 <= Length(DateStr)) and (DateStr[P+2] = ':') then
      begin
        Hour := StrToInt(Copy(DateStr, P, 2));
        Minute := StrToInt(Copy(DateStr, P+3, 2));
        HasTime := True;
        P := P + 5;

        if (P <= Length(DateStr)) and (DateStr[P] = ':') then
        begin
          Second := StrToInt(Copy(DateStr, P+1, 2));
          P := P + 3;

          // Parse fractional seconds if present
          if (P <= Length(DateStr)) and (DateStr[P] = '.') then
          begin
            Inc(P);
            FracStr := '';
            while (P <= Length(DateStr)) and (DateStr[P] in ['0'..'9']) do
            begin
              FracStr := FracStr + DateStr[P];
              Inc(P);
            end;
            if Length(FracStr) > 0 then
              MilliSecond := StrToInt(Copy(FracStr + '000', 1, 3));
          end;
        end;
      end;
    end;

    // Create DateTime value
    if HasDate then
      DT := EncodeDate(Year, Month, Day)
    else
      DT := 0;
      
    if HasTime then
      DT := DT + EncodeTime(Hour, Minute, Second, MilliSecond);

    if HasDate and HasTime and (P <= Length(DateStr)) and
       (DateStr[P] in ['Z', 'z', '+', '-']) then
    begin
      HasOffset := True;
      if DateStr[P] in ['+', '-'] then
      begin
        if (P + 5 > Length(DateStr)) or (DateStr[P + 3] <> ':') then
          raise ETOMLParserException.Create('Invalid datetime offset');
        OffsetHour := StrToInt(Copy(DateStr, P + 1, 2));
        OffsetMinute := StrToInt(Copy(DateStr, P + 4, 2));
        if (OffsetHour > 23) or (OffsetMinute > 59) then
          raise ETOMLParserException.Create('Datetime offset is out of range');
      end;
    end;
      
    if not (HasDate or HasTime) then
      raise ETOMLParserException.CreateFmt('Invalid datetime format: %s at line %d, column %d',
        [DateStr, FCurrentToken.Line, FCurrentToken.Column]);
        
    if HasOffset then
      DateTimeKind := tdtOffsetDateTime
    else if HasDate and HasTime then
      DateTimeKind := tdtLocalDateTime
    else if HasDate then
      DateTimeKind := tdtLocalDate
    else
      DateTimeKind := tdtLocalTime;

  except
    on E: Exception do
      raise ETOMLParserException.CreateFmt('Error parsing datetime: %s at line %d, column %d',
        [E.Message, FCurrentToken.Line, FCurrentToken.Column]);
  end;
  
  Advance;
  Result := TTOMLDateTime.Create(DT, DateTimeKind, DateStr);
end;

function TTOMLParser.ParseArray: TTOMLArray;
var
  ItemValue: TTOMLValue;
begin
  Result := TTOMLArray.Create;
  try
    Expect(ttLBracket);
    
    while FCurrentToken.TokenType <> ttRBracket do
    begin
      // Skip any newlines between array elements.
      while FCurrentToken.TokenType = ttNewLine do
        Advance;

      if FCurrentToken.TokenType = ttRBracket then
        Break;

      ItemValue := ParseValue;
      Result.Add(ItemValue);

      // Skip any newlines after array elements before comma.
      while FCurrentToken.TokenType = ttNewLine do
        Advance;

      if not Match(ttComma) then
        Break;
    end;
    
    Expect(ttRBracket);
    SetNodeState(Result, tnsStaticArray);
  except
    Result.Free;
    raise;
  end;
end;

procedure TTOMLParser.SkipNewLines(AKeyMode: Boolean);
begin
  while FCurrentToken.TokenType = ttNewLine do
  begin
    FLexer.KeyMode := AKeyMode;
    Advance;
  end;
end;

function TTOMLParser.ParseInlineTable: TTOMLTable;
var
  KeyPair: TTOMLKeyValuePair;
  Section, KeyLine: Integer;
begin
  Result := TTOMLTable.Create;
  Inc(FSectionId);
  Section := FSectionId;
  try
    FLexer.KeyMode := True;
    Expect(ttLBrace);

    // TOML 1.1: newlines, comments and a trailing comma are allowed.
    SkipNewLines(True);
    while FCurrentToken.TokenType <> ttRBrace do
    begin
      KeyLine := FCurrentToken.Line;
      KeyPair := ParseKeyValue;
      try
        AddKeyValue(Result, KeyPair.Key, KeyPair.Value, Section, KeyLine);
      except
        KeyPair.Value.Free;
        raise;
      end;

      SkipNewLines(True);
      if FCurrentToken.TokenType <> ttComma then
        Break;
      FLexer.KeyMode := True;
      Advance;
      SkipNewLines(True);
    end;

    FLexer.KeyMode := False;
    Expect(ttRBrace);
    SetNodeState(Result, tnsInline);
  except
    Result.Free;
    raise;
  end;
end;

function TTOMLParser.ParseKey: string;
begin
  if FCurrentToken.TokenType = ttString then
  begin
    Result := FCurrentToken.Value;
    Advance;
  end
  else if FCurrentToken.TokenType in [ttIdentifier, ttInteger, ttFloat, ttDateTime] then
  begin
    Result := FCurrentToken.Value;
    Advance;
  end
  else
    raise ETOMLParserException.CreateFmt('Expected string or identifier but got %s at line %d, column %d',
      [GetEnumName(TypeInfo(TTokenType), Ord(FCurrentToken.TokenType)),
       FCurrentToken.Line, FCurrentToken.Column]);
end;

function TTOMLParser.ParseKeyValue: TTOMLKeyValuePair;
var
  Key: string;
  Value: TTOMLValue;
begin
  Key := ParseKey;
  Key := IntToStr(Length(Key)) + ':' + Key;
  Value := nil;
  
  try
    while Match(ttDot) do
    begin
      Result.Key := ParseKey;
      Key := Key + IntToStr(Length(Result.Key)) + ':' + Result.Key;
    end;
      
    FLexer.KeyMode := False;
    Expect(ttEqual);
    Value := ParseValue;
    Result := TTOMLKeyValuePair.Create(Key, Value);
  except
    Value.Free;
    raise;
  end;
end;

procedure TTOMLParser.SetNodeState(ANode: TTOMLValue; AState: TTOMLNodeState;
  ASection: Integer);
var
  Info: TTOMLNodeInfo;
begin
  Info.State := AState;
  Info.Section := ASection;
  FNodeInfo.AddOrSetValue(ANode, Info);
end;

function TTOMLParser.OpenTable(APath: TStringList;
  AIsArrayOfTables: Boolean): TTOMLTable;
var
  i: Integer;
  Key: string;
  Value: TTOMLValue;
  ArrayValue: TTOMLArray;
  NewTable: TTOMLTable;
  Info: TTOMLNodeInfo;
begin
  Result := FRootTable;

  // Walk the intermediate path components. Missing ones become implicit tables.
  for i := 0 to APath.Count - 2 do
  begin
    Key := APath[i];
    if not Result.TryGetValue(Key, Value) then
    begin
      Value := TTOMLTable.Create;
      Result.Add(Key, Value);
      SetNodeState(Value, tnsImplicit);
    end;

    if not FNodeInfo.TryGetValue(Value, Info) then
      raise ETOMLParserException.CreateFmt(
        'Key %s is not a table or array of tables at line %d, column %d',
        [Key, FCurrentToken.Line, FCurrentToken.Column]);

    if Value is TTOMLArray then
    begin
      // Only arrays of tables can be walked; static arrays are fixed.
      if Info.State <> tnsTableArray then
        raise ETOMLParserException.CreateFmt(
          'Static array %s cannot be extended at line %d, column %d',
          [Key, FCurrentToken.Line, FCurrentToken.Column]);
      ArrayValue := TTOMLArray(Value);
      if ArrayValue.Count = 0 then
        raise ETOMLParserException.CreateFmt('Array %s is empty at line %d, column %d',
          [Key, FCurrentToken.Line, FCurrentToken.Column]);
      Value := ArrayValue.Items[ArrayValue.Count - 1];
      if not FNodeInfo.TryGetValue(Value, Info) then
        raise ETOMLParserException.CreateFmt(
          'Key %s is not a table or array of tables at line %d, column %d',
          [Key, FCurrentToken.Line, FCurrentToken.Column]);
    end;

    if not (Value is TTOMLTable) then
      raise ETOMLParserException.CreateFmt(
        'Key %s is not a table or array of tables at line %d, column %d',
        [Key, FCurrentToken.Line, FCurrentToken.Column]);
    // Sub-tables may hang off a dotted-key table, but never off an inline one.
    if Info.State = tnsInline then
      raise ETOMLParserException.CreateFmt(
        'Inline table %s cannot be extended at line %d, column %d',
        [Key, FCurrentToken.Line, FCurrentToken.Column]);
    Result := TTOMLTable(Value);
  end;

  Key := APath[APath.Count - 1];
  if AIsArrayOfTables then
  begin
    if not Result.TryGetValue(Key, Value) then
    begin
      ArrayValue := TTOMLArray.Create;
      Result.Add(Key, ArrayValue);
      SetNodeState(ArrayValue, tnsTableArray);
      Value := ArrayValue;
    end;

    if not ((Value is TTOMLArray) and FNodeInfo.TryGetValue(Value, Info) and
            (Info.State = tnsTableArray)) then
      raise ETOMLParserException.CreateFmt('Key %s is not an array of tables at line %d, column %d',
        [Key, FCurrentToken.Line, FCurrentToken.Column]);

    NewTable := TTOMLTable.Create;
    TTOMLArray(Value).Add(NewTable);
    SetNodeState(NewTable, tnsExplicit);
    Result := NewTable;
  end
  else
  begin
    if not Result.TryGetValue(Key, Value) then
    begin
      Value := TTOMLTable.Create;
      Result.Add(Key, Value);
    end
    else if not ((Value is TTOMLTable) and FNodeInfo.TryGetValue(Value, Info) and
                 (Info.State = tnsImplicit)) then
      // Only a table implicitly created by an earlier sub-table header can be
      // defined here; anything else would be a redefinition.
      raise ETOMLParserException.CreateFmt('Table %s is already defined at line %d, column %d',
        [Key, FCurrentToken.Line, FCurrentToken.Column]);

    SetNodeState(Value, tnsExplicit);
    Result := TTOMLTable(Value);
  end;
end;

procedure TTOMLParser.AddKeyValue(ATable: TTOMLTable;
  const AEncodedKey: string; AValue: TTOMLValue; ASection, ALine: Integer);
var
  Position, ColonPosition, PartLength: Integer;
  KeyPart: string;
  CurrentTable: TTOMLTable;
  ExistingValue: TTOMLValue;
  Info: TTOMLNodeInfo;
begin
  Position := 1;
  CurrentTable := ATable;

  while Position <= Length(AEncodedKey) do
  begin
    ColonPosition := Position;
    while (ColonPosition <= Length(AEncodedKey)) and
          (AEncodedKey[ColonPosition] in ['0'..'9']) do
      Inc(ColonPosition);
    if (ColonPosition > Length(AEncodedKey)) or
       (AEncodedKey[ColonPosition] <> ':') then
      raise ETOMLParserException.Create('Invalid encoded key path');

    PartLength := StrToInt(Copy(AEncodedKey, Position, ColonPosition - Position));
    Position := ColonPosition + 1;
    KeyPart := Copy(AEncodedKey, Position, PartLength);
    Inc(Position, PartLength);

    if Position > Length(AEncodedKey) then
    begin
      if CurrentTable.Contains(KeyPart) then
        raise ETOMLParserException.CreateFmt(
          'Duplicate key "%s" at line %d', [KeyPart, ALine]);
      CurrentTable.Add(KeyPart, AValue);
      Exit;
    end;

    if not CurrentTable.TryGetValue(KeyPart, ExistingValue) then
    begin
      ExistingValue := TTOMLTable.Create;
      CurrentTable.Add(KeyPart, ExistingValue);
      SetNodeState(ExistingValue, tnsDotted, ASection);
    end;

    // A dotted key may only extend a table that a dotted key of the same
    // section created; header-defined and inline tables are off limits.
    if not ((ExistingValue is TTOMLTable) and
            FNodeInfo.TryGetValue(ExistingValue, Info) and
            (Info.State = tnsDotted) and (Info.Section = ASection)) then
      raise ETOMLParserException.CreateFmt(
        'Key "%s" cannot be extended with a dotted key', [KeyPart]);
    CurrentTable := TTOMLTable(ExistingValue);
  end;
end;

function TTOMLParser.Parse: TTOMLTable;
var
  CurrentTable: TTOMLTable;
  CurrentSection, KeyLine: Integer;
  TablePath: TStringList;
  KeyPair: TTOMLKeyValuePair;
  IsArrayOfTables: Boolean;
begin
  Result := TTOMLTable.Create;
  FRootTable := Result;
  FSectionId := 0;
  FNodeInfo.Clear;
  try
    CurrentTable := Result;
    CurrentSection := 0;
    TablePath := TStringList.Create;
    try
      while FCurrentToken.TokenType <> ttEOF do
      begin
        case FCurrentToken.TokenType of
          ttLBracket:
          begin
            IsArrayOfTables := False;
            Advance;

            // Check for array of tables; the two opening brackets must be adjacent
            if (FCurrentToken.TokenType = ttLBracket) and
               not FCurrentToken.SpaceBefore then
            begin
              IsArrayOfTables := True;
              Advance;
            end;

            TablePath.Clear;
            repeat
              TablePath.Add(ParseKey);
            until not Match(ttDot);

            FLexer.KeyMode := False;
            Expect(ttRBracket);
            if IsArrayOfTables then
            begin
              if FCurrentToken.SpaceBefore then
                raise ETOMLParserException.CreateFmt(
                  'Array of tables closing brackets must be adjacent at line %d, column %d',
                  [FCurrentToken.Line, FCurrentToken.Column]);
              Expect(ttRBracket);
            end;

            if not (FCurrentToken.TokenType in [ttNewLine, ttEOF]) then
              raise ETOMLParserException.CreateFmt(
                'Table header must end at line %d, column %d',
                [FCurrentToken.Line, FCurrentToken.Column]);

            CurrentTable := OpenTable(TablePath, IsArrayOfTables);
            Inc(FSectionId);
            CurrentSection := FSectionId;
          end;

          ttIdentifier, ttString, ttInteger, ttFloat, ttDateTime:
          begin
            try
              KeyLine := FCurrentToken.Line;
              KeyPair := ParseKeyValue;
              try
                AddKeyValue(CurrentTable, KeyPair.Key, KeyPair.Value,
                  CurrentSection, KeyLine);
              except
                KeyPair.Value.Free;
                raise;
              end;
            except
              on E: ETOMLParserException do
                raise;
              on E: Exception do
                raise ETOMLParserException.CreateFmt('Error adding key-value pair: %s at line %d, column %d',
                  [E.Message, FCurrentToken.Line, FCurrentToken.Column]);
            end;

            if not (FCurrentToken.TokenType in [ttNewLine, ttEOF]) then
              raise ETOMLParserException.CreateFmt(
                'Key-value pair must end at line %d, column %d',
                [FCurrentToken.Line, FCurrentToken.Column]);
          end;

          ttNewLine:
          begin
            FLexer.KeyMode := True;
            Advance;
          end;
          
          else
            raise ETOMLParserException.CreateFmt('Unexpected token type: %s at line %d, column %d',
              [GetEnumName(TypeInfo(TTokenType), Ord(FCurrentToken.TokenType)),
               FCurrentToken.Line, FCurrentToken.Column]);
        end;
      end;
    finally
      TablePath.Free;
    end;
  except
    Result.Free;
    raise;
  end;
end;

end. 
