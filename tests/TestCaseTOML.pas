unit TestCaseTOML;

{$mode objfpc}{$H+}{$J-}

interface

uses
  SysUtils, Classes, TOML, TOML.Types, fpcunit, testregistry, Math;

type
  TTOMLTestCase = class(TTestCase)
  private
    { Fails the test unless parsing the document raises ETOMLParserException }
    procedure AssertRejected(const ADocument: string);
    { Joins lines with LineEnding, terminating the last one too }
    function Join(const ALines: array of string): string;
  published
    { Basic Types Tests }
    procedure Test01_StringValue;
    procedure Test02_IntegerValue;
    procedure Test03_FloatValue;
    procedure Test04_BooleanTrueValue;
    procedure Test05_BooleanFalseValue;
    procedure Test06_DateTimeValue;
    
    { Array Tests }
    procedure Test10_IntegerArray;
    procedure Test11_StringArray;
    procedure Test12_MixedArrayInteger;
    procedure Test13_MixedArrayString;
    procedure Test14_MixedArrayBoolean;
    procedure Test15_EmptyArray;
    procedure Test16_InlineTableArray;
    
    { Table Tests }
    procedure Test20_BasicTableString;
    procedure Test21_BasicTableInteger;
    procedure Test22_InlineTableString;
    procedure Test23_InlineTableInteger;
    procedure Test24_EmptyTable;
    procedure Test25_NestedTable;
    
    { Serialization Tests }
    procedure Test30_SerializeString;
    procedure Test31_SerializeInteger;
    procedure Test32_SerializeFloat;
    procedure Test33_SerializeBoolean;
    procedure Test34_SerializeArray;
    procedure Test35_SerializeTable;
    procedure Test36_SerializeNestedTable;
    procedure Test36_1_SerializeHierarchicalNestedTable;
    procedure Test36_2_SerializeLiteralDottedKeyTable;
    procedure Test37_SerializeArrayOfTables;
    procedure Test37_1_SerializeArrayOfTablesWithQuotedKey;
    
    { Error Cases }
    procedure Test40_InvalidInteger;
    procedure Test41_InvalidFloat;
    procedure Test42_InvalidDateTime;
    procedure Test43_InvalidTableKey;
    procedure Test44_DuplicateKey;
    
    { TOML Specification Tests }
    procedure Test50_MultilineString;
    procedure Test50_1_UnicodeEscapeSequences;
    procedure Test50_2_BasicStringAdditionalEscapes;
    procedure Test50_3_MultilineBasicBackslashTrim;
    procedure Test50_4_RejectInvalidBasicStringEscape;
    procedure Test51_LiteralString;
    procedure Test52_MultilineLiteralString;
    procedure Test52_1_MultilineLiteralStringSkipsInitialNewline;
    procedure Test53_IntegerWithUnderscores;
    procedure Test53_1_InvalidNumericUnderscores;
    procedure Test54_HexOctBinIntegers;
    procedure Test55_FloatWithUnderscores;
    procedure Test55_1_RejectHexFloat;
    procedure Test56_LocalDateTime;
    procedure Test56_1_SpaceSeparatedLocalDateTime;
    procedure Test57_LocalDate;
    procedure Test58_LocalTime;
    procedure Test59_ArrayOfTables;
    procedure Test60_DottedTableArray;
    
    { Additional TOML Specification Tests }
    procedure Test61_PositiveInf;
    procedure Test61_NegativeInf;
    procedure Test61_NotANumber;
    procedure Test62_OffsetDateTime;
    procedure Test63_MultilineArray;
    procedure Test64_QuotedKeys;
    procedure Test64_1_DottedQuotedKeysInInlineTable;
    procedure Test65_SuperTables;
    procedure Test66_WhitespaceHandling;
    procedure Test67_ArrayTypeValidation;
    procedure Test68_KeyValidation;
    procedure Test69_TableArrayNesting;
    procedure Test69_1_ArrayOfTablesWithSubtables;
    procedure Test70_ComplexKeys;
    procedure Test71_HierarchicalNestedTable;
    procedure Test72_LiteralDottedKeyTable;
    procedure Test73_ArrayTrailingComma;
    procedure Test74_DateTimeKindsAndRawValues;
    procedure Test75_DottedKeysCreateNestedTables;
    procedure Test76_StrictLexicalRejections;
    procedure Test77_DateTimeSerializationPreservesOffset;
    procedure Test78_BareKeyForms;
    procedure Test79_NumericDottedKeys;
    procedure Test80_DateLikeKeys;
    procedure Test81_TableNameForms;
    procedure Test82_RejectMultilineKeys;
    procedure Test83_RejectMissingKeyValueLineBreak;
    procedure Test84_KeySerializationRoundTrip;

    { TOML 1.1.0 and conformance hardening tests }
    procedure Test85_EscapeAndHexEscapes;
    procedure Test86_OptionalSeconds;
    procedure Test87_LocalDateBeforeComment;
    procedure Test88_InlineTableNewlinesAndTrailingComma;
    procedure Test89_TableRedefinitionRejected;
    procedure Test90_TableDefinitionValidForms;
    procedure Test91_MultilineStringQuoteRuns;
    procedure Test92_BareCarriageReturnRejected;
    procedure Test93_RejectInvalidUTF8;
    procedure Test94_Int64Boundaries;
    procedure Test95_ArrayOfTablesBracketsMustBeAdjacent;
    procedure Test96_SerializerEscapesDelete;
    { Data model and serializer quality }
    procedure Test97_TableKeepsInsertionOrder;
    procedure Test98_SerializerKeepsDocumentOrder;
    procedure Test99_FloatsRoundTripExactly;
    procedure Test100_FloatOutputIgnoresLocale;
    procedure Test101_TablesInsideArraysAreInline;
    procedure Test102_MixedArraysAreNeverDropped;
    procedure Test103_ImplicitParentHeaderOmitted;
    procedure Test104_LongArraysWrap;
    procedure Test105_PathLookups;
    procedure Test106_RemoveFreesValue;
    procedure Test107_StringControlEscapes;
    procedure Test108_TDateTimeSerializesAsLocal;
    procedure Test109_DuplicateKeyReportsLine;
    procedure Test110_SerializeToFileWritesExactText;
  end;

implementation

procedure TTOMLTestCase.Test01_StringValue;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('key = "Hello, World!"');
  try
    AssertTrue('String value exists', Data.TryGetValue('key', Value));
    AssertEquals('String value matches', 'Hello, World!', Value.AsString);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test02_IntegerValue;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('key = 42');
  try
    AssertTrue('Integer value exists', Data.TryGetValue('key', Value));
    AssertEquals('Integer value matches', 42, Value.AsInteger);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test03_FloatValue;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('key = 3.14');
  try
    AssertTrue('Float value exists', Data.TryGetValue('key', Value));
    AssertEquals('Float value matches', 3.14, Value.AsFloat, 0.0001);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test04_BooleanTrueValue;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('key = true');
  try
    AssertTrue('Boolean value exists', Data.TryGetValue('key', Value));
    AssertTrue('Boolean value is true', Value.AsBoolean);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test05_BooleanFalseValue;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('key = false');
  try
    AssertTrue('Boolean value exists', Data.TryGetValue('key', Value));
    AssertFalse('Boolean value is false', Value.AsBoolean);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test06_DateTimeValue;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
  ExpectedDate: TDateTime;
begin
  Data := ParseTOML('key = 2023-01-01T12:00:00Z');
  try
    AssertTrue('DateTime value exists', Data.TryGetValue('key', Value));
    ExpectedDate := EncodeDate(2023, 1, 1) + EncodeTime(12, 0, 0, 0);
    AssertEquals('DateTime value matches', ExpectedDate, Value.AsDateTime);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test10_IntegerArray;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('key = [1, 2, 3]');
  try
    AssertTrue('Array exists', Data.TryGetValue('key', Value));
    AssertEquals('Array has correct size', 3, Value.AsArray.Count);
    AssertEquals('First element matches', 1, Value.AsArray.GetItem(0).AsInteger);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test11_StringArray;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('key = ["a", "b", "c"]');
  try
    AssertTrue('Array exists', Data.TryGetValue('key', Value));
    AssertEquals('Array has correct size', 3, Value.AsArray.Count);
    AssertEquals('First element matches', 'a', Value.AsArray.GetItem(0).AsString);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test12_MixedArrayInteger;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('key = [1, "two", true]');
  try
    AssertTrue('Array exists', Data.TryGetValue('key', Value));
    AssertEquals('First element is integer', 1, Value.AsArray.GetItem(0).AsInteger);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test13_MixedArrayString;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('key = [1, "two", true]');
  try
    AssertTrue('Array exists', Data.TryGetValue('key', Value));
    AssertEquals('Second element is string', 'two', Value.AsArray.GetItem(1).AsString);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test14_MixedArrayBoolean;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('key = [1, "two", true]');
  try
    AssertTrue('Array exists', Data.TryGetValue('key', Value));
    AssertTrue('Third element is boolean true', Value.AsArray.GetItem(2).AsBoolean);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test15_EmptyArray;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('key = []');
  try
    AssertTrue('Array exists', Data.TryGetValue('key', Value));
    AssertEquals('Array is empty', 0, Value.AsArray.Count);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test16_InlineTableArray;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
  FruitsArray: TTOMLArray;
  FruitTable: TTOMLTable;
  SerializedTOML: string;
  ParsedAgain: TTOMLTable;
begin
  TOML := 'fruits = [' + LineEnding +
          '    { name = "apple", color = "red" },' + LineEnding +
          '    { name = "banana", color = "yellow" }' + LineEnding +
          ']';
  
  // Test parsing the TOML format with inline tables in an array
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Fruits array exists', Doc.TryGetValue('fruits', Value));
    AssertTrue('Fruits is an array', Value.ValueType = tvtArray);
    
    FruitsArray := Value.AsArray;
    AssertEquals('Array has 2 items', 2, FruitsArray.Count);
    
    // Check first fruit
    FruitTable := FruitsArray.Items[0].AsTable;
    AssertTrue('First fruit has name', FruitTable.TryGetValue('name', Value));
    AssertEquals('Name is apple', 'apple', Value.AsString);
    AssertTrue('First fruit has color', FruitTable.TryGetValue('color', Value));
    AssertEquals('Color is red', 'red', Value.AsString);
    
    // Check second fruit
    FruitTable := FruitsArray.Items[1].AsTable;
    AssertTrue('Second fruit has name', FruitTable.TryGetValue('name', Value));
    AssertEquals('Name is banana', 'banana', Value.AsString);
    AssertTrue('Second fruit has color', FruitTable.TryGetValue('color', Value));
    AssertEquals('Color is yellow', 'yellow', Value.AsString);
    
    // Test serialization and parsing again
    SerializedTOML := SerializeTOML(Doc);
    ParsedAgain := ParseTOML(SerializedTOML);
    try
      AssertTrue('Re-parsed fruits array exists', ParsedAgain.TryGetValue('fruits', Value));
      AssertTrue('Re-parsed fruits is an array', Value.ValueType = tvtArray);
      
      FruitsArray := Value.AsArray;
      AssertEquals('Re-parsed array has 2 items', 2, FruitsArray.Count);
    finally
      ParsedAgain.Free;
    end;
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test20_BasicTableString;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('[server]' + LineEnding + 'host = "localhost"');
  try
    AssertTrue('Table exists', Data.TryGetValue('server', Value));
    AssertTrue('Host value exists', Value.AsTable.TryGetValue('host', Value));
    AssertEquals('Host value matches', 'localhost', Value.AsString);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test21_BasicTableInteger;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('[server]' + LineEnding + 'port = 8080');
  try
    AssertTrue('Table exists', Data.TryGetValue('server', Value));
    AssertTrue('Port value exists', Value.AsTable.TryGetValue('port', Value));
    AssertEquals('Port value matches', 8080, Value.AsInteger);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test22_InlineTableString;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('server = { host = "localhost" }');
  try
    AssertTrue('Table exists', Data.TryGetValue('server', Value));
    AssertTrue('Host value exists', Value.AsTable.TryGetValue('host', Value));
    AssertEquals('Host value matches', 'localhost', Value.AsString);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test23_InlineTableInteger;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('server = { port = 8080 }');
  try
    AssertTrue('Table exists', Data.TryGetValue('server', Value));
    AssertTrue('Port value exists', Value.AsTable.TryGetValue('port', Value));
    AssertEquals('Port value matches', 8080, Value.AsInteger);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test24_EmptyTable;
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  Data := ParseTOML('[empty]');
  try
    AssertTrue('Table exists', Data.TryGetValue('empty', Value));
    AssertEquals('Table is empty', 0, Value.AsTable.Items.Count);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test25_NestedTable;
var
  Data: TTOMLTable;
  Value, SubValue: TTOMLValue;
begin
  Data := ParseTOML('[server.config]' + LineEnding + 'enabled = true');
  try
    AssertTrue('Server table exists', Data.TryGetValue('server', Value));
    AssertTrue('Config table exists', Value.AsTable.TryGetValue('config', SubValue));
    AssertTrue('Enabled value exists', SubValue.AsTable.TryGetValue('enabled', Value));
    AssertTrue('Enabled value matches', Value.AsBoolean);
  finally
    Data.Free;
  end;
end;

procedure TTOMLTestCase.Test30_SerializeString;
var
  Table: TTOMLTable;
  TOML: string;
begin
  Table := TOMLTable;
  try
    Table.Add('key', TOMLString('value'));
    TOML := SerializeTOML(Table);
    AssertEquals('Serialized string matches', 'key = "value"' + LineEnding, TOML);
  finally
    Table.Free;
  end;
end;

procedure TTOMLTestCase.Test31_SerializeInteger;
var
  Table: TTOMLTable;
  TOML: string;
begin
  Table := TOMLTable;
  try
    Table.Add('key', TOMLInteger(42));
    TOML := SerializeTOML(Table);
    AssertEquals('Serialized integer matches', 'key = 42' + LineEnding, TOML);
  finally
    Table.Free;
  end;
end;

procedure TTOMLTestCase.Test32_SerializeFloat;
var
  Table: TTOMLTable;
  TOML: string;
begin
  Table := TOMLTable;
  try
    Table.Add('key', TOMLFloat(3.14));
    TOML := SerializeTOML(Table);
    AssertEquals('Serialized float matches', 'key = 3.14' + LineEnding, TOML);
  finally
    Table.Free;
  end;
end;

procedure TTOMLTestCase.Test33_SerializeBoolean;
var
  Table: TTOMLTable;
  TOML: string;
begin
  Table := TOMLTable;
  try
    Table.Add('key', TOMLBoolean(True));
    TOML := SerializeTOML(Table);
    AssertEquals('Serialized boolean matches', 'key = true' + LineEnding, TOML);
  finally
    Table.Free;
  end;
end;

procedure TTOMLTestCase.Test34_SerializeArray;
var
  Table: TTOMLTable;
  ArrValue: TTOMLArray;
  TOML: string;
begin
  Table := TOMLTable;
  try
    ArrValue := TOMLArray;
    ArrValue.Add(TOMLInteger(1));
    ArrValue.Add(TOMLInteger(2));
    Table.Add('key', ArrValue);
    TOML := SerializeTOML(Table);
    AssertEquals('Serialized array matches', 'key = [1, 2]' + LineEnding, TOML);
  finally
    Table.Free;
  end;
end;

procedure TTOMLTestCase.Test35_SerializeTable;
var
  Table: TTOMLTable;
  InnerTable: TTOMLTable;
  TOML: string;
begin
  Table := TOMLTable;
  try
    InnerTable := TOMLTable;
    InnerTable.Add('inner', TOMLString('value'));
    Table.Add('outer', InnerTable);
    TOML := SerializeTOML(Table);
    AssertEquals('Serialized table matches', '[outer]' + LineEnding + 'inner = "value"' + LineEnding, TOML);
  finally
    Table.Free;
  end;
end;

procedure TTOMLTestCase.Test36_SerializeNestedTable;
var
  Table: TTOMLTable;
  InnerTable: TTOMLTable;
  TOML: string;
begin
  Table := TOMLTable;
  try
    InnerTable := TOMLTable;
    InnerTable.Add('key', TOMLString('value'));
    Table.Add('table.nested', InnerTable);
    TOML := SerializeTOML(Table);
    AssertEquals('Serialized nested table matches', '["table.nested"]' + LineEnding + 'key = "value"' + LineEnding, TOML);
  finally
    Table.Free;
  end;
end;

procedure TTOMLTestCase.Test36_1_SerializeHierarchicalNestedTable;
var
  RootTable, FruitTable, BananaTable: TTOMLTable;
  TOML: string;
begin
  RootTable := TTOMLTable.Create;
  try
    BananaTable := TTOMLTable.Create;
    BananaTable.Add('color', TTOMLString.Create('yellow'));
    
    FruitTable := TTOMLTable.Create;
    FruitTable.Add('banana', BananaTable);
    
    RootTable.Add('fruit', FruitTable);
    
    TOML := SerializeTOML(RootTable);
    
    // Expected format: [fruit.banana]\ncolor = "yellow"
    AssertTrue('TOML contains fruit.banana section', Pos('[fruit.banana]', TOML) > 0);
    AssertTrue('TOML contains color = "yellow"', Pos('color = "yellow"', TOML) > 0);
    
    // Make sure improper format isn't present
    AssertEquals('TOML should not have separate [banana] section', 0, Pos('[banana]', TOML));
  finally
    RootTable.Free;
  end;
end;

procedure TTOMLTestCase.Test36_2_SerializeLiteralDottedKeyTable;
var
  RootTable, ValueTable: TTOMLTable;
  TOML: string;
begin
  RootTable := TTOMLTable.Create;
  try
    // Create a table with a value
    ValueTable := TTOMLTable.Create;
    ValueTable.Add('color', TTOMLString.Create('red'));
    
    // Add it with a key containing dots (should be treated as a literal key, not a path)
    RootTable.Add('fruit.apple', ValueTable);
    
    TOML := SerializeTOML(RootTable);
    
    // Expected format: ["fruit.apple"]\ncolor = "red"
    AssertTrue('TOML contains quoted key section ["fruit.apple"]', 
      Pos('["fruit.apple"]', TOML) > 0);
    AssertTrue('TOML contains color = "red"', 
      Pos('color = "red"', TOML) > 0);
    
    // Make sure improper format isn't present
    // It shouldn't interpret as [fruit.apple] (without quotes)
    AssertEquals('TOML should not have unquoted [fruit.apple] section', 
      0, Pos('[fruit.apple]', TOML));
  finally
    RootTable.Free;
  end;
end;

procedure TTOMLTestCase.Test37_SerializeArrayOfTables;
var
  Doc: TTOMLTable;
  Products: TTOMLArray;
  Product1, Product2: TTOMLTable;
  TOML: string;
  ParsedDoc: TTOMLTable;
  Value: TTOMLValue;
  ParsedProducts: TTOMLArray;
begin
  // Create a document with an array of tables
  Doc := TTOMLTable.Create;
  try
    Products := TTOMLArray.Create;
    Doc.Add('products', Products);
    
    // First product
    Product1 := TTOMLTable.Create;
    Product1.Add('name', TTOMLString.Create('Hammer'));
    Product1.Add('sku', TTOMLInteger.Create(738594937));
    Products.Add(Product1);
    
    // Second product
    Product2 := TTOMLTable.Create;
    Product2.Add('name', TTOMLString.Create('Nail'));
    Product2.Add('sku', TTOMLInteger.Create(284758393));
    Product2.Add('color', TTOMLString.Create('gray'));
    Products.Add(Product2);
    
    // Serialize the document
    TOML := SerializeTOML(Doc);
    
    // Verify serialization format - should use [[products]] format
    AssertTrue('Serialized output contains [[products]]', Pos('[[products]]', TOML) > 0);
    
    // Parse the serialized output
    ParsedDoc := ParseTOML(TOML);
    try
      AssertTrue('Parsed document has products', ParsedDoc.TryGetValue('products', Value));
      ParsedProducts := Value.AsArray;
      AssertEquals('Parsed products array has 2 items', 2, ParsedProducts.Count);
      
      // Check first product
      AssertTrue('First product has name', 
        ParsedProducts.Items[0].AsTable.TryGetValue('name', Value));
      AssertEquals('First product name is Hammer', 'Hammer', Value.AsString);
      
      // Check second product
      AssertTrue('Second product has name', 
        ParsedProducts.Items[1].AsTable.TryGetValue('name', Value));
      AssertEquals('Second product name is Nail', 'Nail', Value.AsString);
      AssertTrue('Second product has color', 
        ParsedProducts.Items[1].AsTable.TryGetValue('color', Value));
      AssertEquals('Second product color is gray', 'gray', Value.AsString);
    finally
      ParsedDoc.Free;
    end;
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test37_1_SerializeArrayOfTablesWithQuotedKey;
var
  Doc: TTOMLTable;
  Items: TTOMLArray;
  Entry: TTOMLTable;
  TOML: string;
  ParsedDoc: TTOMLTable;
  Value: TTOMLValue;
begin
  Doc := TTOMLTable.Create;
  try
    Items := TTOMLArray.Create;
    Entry := TTOMLTable.Create;
    Entry.Add('name', TTOMLString.Create('apple'));
    Items.Add(Entry);
    Doc.Add('fruit.apple', Items);

    TOML := SerializeTOML(Doc);
    AssertTrue('Array-of-table header is quoted as one key',
      Pos('[["fruit.apple"]]', TOML) > 0);

    ParsedDoc := ParseTOML(TOML);
    try
      AssertTrue('Quoted array-of-table key exists', ParsedDoc.TryGetValue('fruit.apple', Value));
      AssertEquals('Quoted array-of-table count matches', 1, Value.AsArray.Count);
      AssertTrue('Round-tripped item exists',
        Value.AsArray.Items[0].AsTable.TryGetValue('name', Value));
      AssertEquals('Round-tripped item name matches', 'apple', Value.AsString);
    finally
      ParsedDoc.Free;
    end;
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test40_InvalidInteger;
begin
  try
    ParseTOML('key = 12.34.56');
    Fail('Should raise ETOMLParserException');
  except
    on E: ETOMLParserException do
      ; // Test passes
  end;
end;

procedure TTOMLTestCase.Test41_InvalidFloat;
begin
  try
    ParseTOML('key = 3.14.15');
    Fail('Should raise ETOMLParserException');
  except
    on E: ETOMLParserException do
      ; // Test passes
  end;
end;

procedure TTOMLTestCase.Test42_InvalidDateTime;
begin
  try
    ParseTOML('key = 2023-13-32T25:61:61Z');
    Fail('Should raise ETOMLParserException');
  except
    on E: ETOMLParserException do
      ; // Test passes
  end;
end;

procedure TTOMLTestCase.Test43_InvalidTableKey;
begin
  try
    ParseTOML('[invalid.key!]');
    Fail('Should raise ETOMLParserException');
  except
    on E: ETOMLParserException do
      ; // Test passes
  end;
end;

procedure TTOMLTestCase.Test44_DuplicateKey;
begin
  try
    ParseTOML('key = "first"' + LineEnding + 'key = "second"');
    Fail('Should raise ETOMLParserException');
  except
    on E: ETOMLParserException do
      ; // Test passes
  end;
end;

procedure TTOMLTestCase.Test50_MultilineString;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'str1 = """' + LineEnding +
          'Roses are red' + LineEnding +
          'Violets are blue"""' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('String value exists', Doc.TryGetValue('str1', Value));
    AssertEquals('Roses are red' + LineEnding + 'Violets are blue', 
      Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test50_1_UnicodeEscapeSequences;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
  Expected: string;
begin
  TOML := 'escaped = "Snowman: \u2603, clef: \U0001D11E"' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Escaped value exists', Doc.TryGetValue('escaped', Value));
    Expected := 'Snowman: ' + #$E2#$98#$83 + ', clef: ' + #$F0#$9D#$84#$9E;
    AssertEquals('Unicode escapes are decoded', Expected, Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test50_2_BasicStringAdditionalEscapes;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'escaped = "a\b\f"' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Escaped value exists', Doc.TryGetValue('escaped', Value));
    AssertEquals('Basic string supports \\b and \\f', 'a' + #8 + #12, Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test50_3_MultilineBasicBackslashTrim;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'str = """' + LineEnding +
          'The quick \' + LineEnding +
          '  brown \' + LineEnding +
          '  fox"""' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Multiline string exists', Doc.TryGetValue('str', Value));
    AssertEquals('Line-ending backslashes trim newlines and indentation',
      'The quick brown fox', Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test50_4_RejectInvalidBasicStringEscape;
begin
  try
    ParseTOML('escaped = "a\''b"');
    Fail('Invalid basic string escape should be rejected');
  except
    on E: ETOMLParserException do
      ;
  end;
end;

procedure TTOMLTestCase.Test51_LiteralString;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'winpath = ''C:\Users\nodejs\templates''' + LineEnding +
          'winpath2 = ''\\ServerX\admin$\system32\''' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('First path exists', Doc.TryGetValue('winpath', Value));
    AssertEquals('C:\Users\nodejs\templates', Value.AsString);
    AssertTrue('Second path exists', Doc.TryGetValue('winpath2', Value));
    AssertEquals('\\ServerX\admin$\system32\', Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test52_MultilineLiteralString;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'regex = ''''''I [dw]on''t need \d{2} apples''''''';
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Regex exists', Doc.TryGetValue('regex', Value));
    AssertEquals('I [dw]on''t need \d{2} apples', Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test52_1_MultilineLiteralStringSkipsInitialNewline;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'literal = ''''''' + LineEnding +
          'alpha' + LineEnding +
          'beta''''''' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Literal value exists', Doc.TryGetValue('literal', Value));
    AssertEquals('Initial newline is trimmed from multiline literal strings',
      'alpha' + LineEnding + 'beta', Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test53_IntegerWithUnderscores;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'int1 = 1_000' + LineEnding +
          'int2 = 5_349_221' + LineEnding +
          'int3 = 1_2_3_4_5' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('First integer exists', Doc.TryGetValue('int1', Value));
    AssertEquals(1000, Value.AsInteger);
    AssertTrue('Second integer exists', Doc.TryGetValue('int2', Value));
    AssertEquals(5349221, Value.AsInteger);
    AssertTrue('Third integer exists', Doc.TryGetValue('int3', Value));
    AssertEquals(12345, Value.AsInteger);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test53_1_InvalidNumericUnderscores;
begin
  try
    ParseTOML('bad = 1__000');
    Fail('Double underscores should be rejected');
  except
    on E: ETOMLParserException do
      ;
  end;

  try
    ParseTOML('bad = 1000_');
    Fail('Trailing underscores should be rejected');
  except
    on E: ETOMLParserException do
      ;
  end;

  try
    ParseTOML('bad = 1_.5');
    Fail('Underscores adjacent to decimal points should be rejected');
  except
    on E: ETOMLParserException do
      ;
  end;

  try
    ParseTOML('bad = 1e_10');
    Fail('Underscores adjacent to exponents should be rejected');
  except
    on E: ETOMLParserException do
      ;
  end;
end;

procedure TTOMLTestCase.Test54_HexOctBinIntegers;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'hex = 0xDEADBEEF' + LineEnding +
          'oct = 0o755' + LineEnding +
          'bin = 0b11010110' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Hex exists', Doc.TryGetValue('hex', Value));
    AssertEquals(3735928559, Value.AsInteger);
    AssertTrue('Oct exists', Doc.TryGetValue('oct', Value));
    AssertEquals(493, Value.AsInteger);
    AssertTrue('Bin exists', Doc.TryGetValue('bin', Value));
    AssertEquals(214, Value.AsInteger);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test55_FloatWithUnderscores;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'float1 = 1_000.000_001' + LineEnding +
          'float2 = 1e1_0' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('First float exists', Doc.TryGetValue('float1', Value));
    AssertEquals(1000.000001, Value.AsFloat, 0.000001);
    AssertTrue('Second float exists', Doc.TryGetValue('float2', Value));
    AssertEquals(1e10, Value.AsFloat, 0.0);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test55_1_RejectHexFloat;
begin
  try
    ParseTOML('bad = 0x1.fp3');
    Fail('Hexadecimal floating-point syntax should be rejected');
  except
    on E: ETOMLParserException do
      ;
  end;
end;

procedure TTOMLTestCase.Test56_LocalDateTime;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'ldt1 = 1979-05-27T07:32:00' + LineEnding +
          'ldt2 = 1979-05-27T00:32:00.999999' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('First datetime exists', Doc.TryGetValue('ldt1', Value));
    AssertEquals('1979-05-27T07:32:00', 
      FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Value.AsDateTime));
    AssertTrue('Second datetime exists', Doc.TryGetValue('ldt2', Value));
    AssertEquals('1979-05-27T00:32:00.999', 
      FormatDateTime('yyyy-mm-dd"T"hh:nn:ss.zzz', Value.AsDateTime));
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test56_1_SpaceSeparatedLocalDateTime;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'ldt = 1979-05-27 07:32:00' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Space-separated datetime exists', Doc.TryGetValue('ldt', Value));
    AssertEquals('1979-05-27T07:32:00',
      FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Value.AsDateTime));
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test57_LocalDate;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'date1 = 1979-05-27' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Date exists', Doc.TryGetValue('date1', Value));
    AssertEquals('1979-05-27', FormatDateTime('yyyy-mm-dd', Value.AsDateTime));
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test58_LocalTime;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'time = 07:32:00';
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Time exists', Doc.TryGetValue('time', Value));
    AssertEquals('07:32:00', FormatDateTime('hh:nn:ss', Value.AsDateTime));
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test59_ArrayOfTables;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
  Products: TTOMLArray;
  ProductTable: TTOMLTable;
begin
  TOML := '[[products]]' + LineEnding +
          'name = "Hammer"' + LineEnding +
          'sku = 738594937' + LineEnding +
          '' + LineEnding +
          '[[products]]' + LineEnding +
          'name = "Nail"' + LineEnding +
          'sku = 284758393' + LineEnding +
          'color = "gray"' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Products array exists', Doc.TryGetValue('products', Value));
    Products := Value.AsArray;
    AssertEquals(2, Products.Count);
    
    ProductTable := Products.Items[0].AsTable;
    AssertTrue('First product name exists', ProductTable.TryGetValue('name', Value));
    AssertEquals('Hammer', Value.AsString);
    AssertTrue('First product sku exists', ProductTable.TryGetValue('sku', Value));
    AssertEquals(738594937, Value.AsInteger);
    
    ProductTable := Products.Items[1].AsTable;
    AssertTrue('Second product name exists', ProductTable.TryGetValue('name', Value));
    AssertEquals('Nail', Value.AsString);
    AssertTrue('Second product sku exists', ProductTable.TryGetValue('sku', Value));
    AssertEquals(284758393, Value.AsInteger);
    AssertTrue('Second product color exists', ProductTable.TryGetValue('color', Value));
    AssertEquals('gray', Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test60_DottedTableArray;
var
  TOML: string;
  Doc: TTOMLTable;
  Value, SubValue: TTOMLValue;
  Fruits: TTOMLArray;
  FruitTable: TTOMLTable;
begin
  TOML := '[[fruits]]' + LineEnding +
          'name = "apple"' + LineEnding +
          'physical = { color = "red", shape = "round" }' + LineEnding +
          'varieties = { name = "red delicious", color = "red" }' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Fruits array exists', Doc.TryGetValue('fruits', Value));
    Fruits := Value.AsArray;
    AssertEquals(1, Fruits.Count);
    
    FruitTable := Fruits.Items[0].AsTable;
    AssertTrue('Fruit name exists', FruitTable.TryGetValue('name', Value));
    AssertEquals('apple', Value.AsString);
    
    AssertTrue('Physical exists', FruitTable.TryGetValue('physical', Value));
    AssertTrue('Color exists', Value.AsTable.TryGetValue('color', SubValue));
    AssertEquals('red', SubValue.AsString);
    AssertTrue('Shape exists', Value.AsTable.TryGetValue('shape', SubValue));
    AssertEquals('round', SubValue.AsString);
    
    AssertTrue('Varieties exists', FruitTable.TryGetValue('varieties', Value));
    AssertTrue('Variety name exists', Value.AsTable.TryGetValue('name', SubValue));
    AssertEquals('red delicious', SubValue.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test61_PositiveInf;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'pos_inf = inf';
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Positive infinity exists', Doc.TryGetValue('pos_inf', Value));
    AssertTrue('Positive infinity check', IsInfinite(Value.AsFloat) and (Value.AsFloat > 0));
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test61_NegativeInf;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'neg_inf = -inf';
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Negative infinity exists', Doc.TryGetValue('neg_inf', Value));
    AssertTrue('Negative infinity check', IsInfinite(Value.AsFloat) and (Value.AsFloat < 0));
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test61_NotANumber;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'not_num = nan';
  Doc := ParseTOML(TOML);
  try
    AssertTrue('NaN exists', Doc.TryGetValue('not_num', Value));
    AssertTrue('NaN check', IsNan(Value.AsFloat));
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test62_OffsetDateTime;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'odt1 = 1979-05-27T07:32:00Z' + LineEnding +
          'odt2 = 1979-05-27T07:32:00-07:00' + LineEnding +
          'odt3 = 1979-05-27T07:32:00.999Z' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('UTC time exists', Doc.TryGetValue('odt1', Value));
    AssertEquals('UTC time format', '1979-05-27T07:32:00Z', 
      FormatDateTime('yyyy-mm-dd"T"hh:nn:ss"Z"', Value.AsDateTime));
    
    AssertTrue('Negative offset time exists', Doc.TryGetValue('odt2', Value));
    AssertEquals('Negative offset format', '1979-05-27T07:32:00', 
      FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Value.AsDateTime));
    
    AssertTrue('Time with fraction exists', Doc.TryGetValue('odt3', Value));
    AssertEquals('Fractional time format', '1979-05-27T07:32:00.999', 
      FormatDateTime('yyyy-mm-dd"T"hh:nn:ss.zzz', Value.AsDateTime));
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test63_MultilineArray;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'numbers = [ 1, 2, 3 ]' + LineEnding +
          'colors = [ "red", "yellow", "green" ]';
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Numbers array exists', Doc.TryGetValue('numbers', Value));
    AssertEquals('Numbers array size', 3, Value.AsArray.Count);
    AssertEquals('Numbers array item 1', 1, Value.AsArray.Items[0].AsInteger);
    AssertEquals('Numbers array item 2', 2, Value.AsArray.Items[1].AsInteger);
    AssertEquals('Numbers array item 3', 3, Value.AsArray.Items[2].AsInteger);
    
    AssertTrue('Colors array exists', Doc.TryGetValue('colors', Value));
    AssertEquals('Colors array size', 3, Value.AsArray.Count);
    AssertEquals('Colors array item 1', 'red', Value.AsArray.Items[0].AsString);
    AssertEquals('Colors array item 2', 'yellow', Value.AsArray.Items[1].AsString);
    AssertEquals('Colors array item 3', 'green', Value.AsArray.Items[2].AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test64_QuotedKeys;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := '"127.0.0.1" = "localhost"' + LineEnding +
          '"character encoding" = "UTF-8"' + LineEnding +
          '''quoted "value"'' = "value"' + LineEnding +
          '"ʎǝʞ" = "key"' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('IP address key exists', Doc.TryGetValue('127.0.0.1', Value));
    AssertEquals('localhost', Value.AsString);
    
    AssertTrue('Spaced key exists', Doc.TryGetValue('character encoding', Value));
    AssertEquals('UTF-8', Value.AsString);
    
    AssertTrue('Quoted value in key exists', Doc.TryGetValue('quoted "value"', Value));
    AssertEquals('value', Value.AsString);
    
    AssertTrue('Unicode key exists', Doc.TryGetValue('ʎǝʞ', Value));
    AssertEquals('key', Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test64_1_DottedQuotedKeysInInlineTable;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
  InlineTable, WebTable: TTOMLTable;
begin
  TOML := 'site = { "google.com" = true, web."example.org" = false }' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Inline table exists', Doc.TryGetValue('site', Value));
    InlineTable := Value.AsTable;

    AssertTrue('Quoted inline key exists', InlineTable.TryGetValue('google.com', Value));
    AssertTrue('Quoted inline key value matches', Value.AsBoolean);

    AssertTrue('Dotted inline table exists', InlineTable.TryGetValue('web', Value));
    WebTable := Value.AsTable;
    AssertTrue('Quoted component remains literal', WebTable.TryGetValue('example.org', Value));
    AssertFalse('Dotted quoted inline key value matches', Value.AsBoolean);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test65_SuperTables;
var
  TOML: string;
  Doc: TTOMLTable;
  Value, SubValue: TTOMLValue;
begin
  TOML := '[a.b]' + LineEnding +
          'c = 1' + LineEnding +
          '' + LineEnding +
          '[a]' + LineEnding +  // defining super-table after subtable
          'd = 2' + LineEnding +
          '' + LineEnding +
          '[x.y.z]' + LineEnding +  // implicit super-table creation
          'key = "value"' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Table a exists', Doc.TryGetValue('a', Value));
    AssertTrue('Value d exists', Value.AsTable.TryGetValue('d', SubValue));
    AssertEquals(2, SubValue.AsInteger);
    
    AssertTrue('Table b exists', Value.AsTable.TryGetValue('b', SubValue));
    AssertTrue('Value c exists', SubValue.AsTable.TryGetValue('c', Value));
    AssertEquals(1, Value.AsInteger);
    
    AssertTrue('Table x exists', Doc.TryGetValue('x', Value));
    AssertTrue('Table y exists', Value.AsTable.TryGetValue('y', SubValue));
    AssertTrue('Table z exists', SubValue.AsTable.TryGetValue('z', Value));
    AssertTrue('Key exists', Value.AsTable.TryGetValue('key', SubValue));
    AssertEquals('value', SubValue.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test66_WhitespaceHandling;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'key1 = "value"     # comment' + LineEnding +
          'key2 = "value"  # comment with multiple spaces' + LineEnding +
          '  key3 = "value"   # indented key' + LineEnding +
          'key4   =    "value"    ' + LineEnding +  // excessive spaces
          '  [table]   ' + LineEnding +
          '  indent = "value"  ' + LineEnding;
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Key1 exists', Doc.TryGetValue('key1', Value));
    AssertEquals('value', Value.AsString);
    AssertTrue('Key2 exists', Doc.TryGetValue('key2', Value));
    AssertEquals('value', Value.AsString);
    AssertTrue('Key3 exists', Doc.TryGetValue('key3', Value));
    AssertEquals('value', Value.AsString);
    AssertTrue('Key4 exists', Doc.TryGetValue('key4', Value));
    AssertEquals('value', Value.AsString);
    
    AssertTrue('Table exists', Doc.TryGetValue('table', Value));
    AssertTrue('Indented value exists', Value.AsTable.TryGetValue('indent', Value));
    AssertEquals('value', Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test67_ArrayTypeValidation; 
var
  Data: TTOMLTable;
  Value: TTOMLValue;
begin
  // Test 1: Mixed Types
  try
    Data := ParseTOML('mixed = [1, "string", true]');
    try
      AssertTrue('Array exists', Data.TryGetValue('mixed', Value));
      AssertEquals('Array count', 3, Value.AsArray.Count);
    finally
      Data.Free;
    end;
  except
    on E: ETOMLParserException do
      Fail('Mixed-type arrays should be allowed');
  end;
  
  // Test 2: Mixed Numbers
  try
    Data := ParseTOML('numbers = [1, 2.0]');
    try
      AssertTrue('Numbers array exists', Data.TryGetValue('numbers', Value));
      AssertEquals('Numbers array count', 2, Value.AsArray.Count);
    finally
      Data.Free;
    end;
  except
    on E: ETOMLParserException do
      Fail('Mixed number types should be allowed');
  end;
  
  // Test 3: Nested Arrays
  try
    Data := ParseTOML('nested = [[1, 2], [3, 4]]');
    try
      AssertTrue('Nested array exists', Data.TryGetValue('nested', Value));
      AssertEquals('Nested arrays count', 2, Value.AsArray.Count);
    finally
      Data.Free;
    end;
  except
    on E: ETOMLParserException do
      Fail('Nested arrays of same type should be allowed');
  end;
  
  // Test 4: Mixed Array/Non-Array Values
  try
    Data := ParseTOML('mixed_array = [1, [2, 3], 4]');
    try
      AssertTrue('Mixed array exists', Data.TryGetValue('mixed_array', Value));
      AssertEquals('Mixed array count', 3, Value.AsArray.Count);
    finally
      Data.Free;
    end;
  except
    on E: ETOMLParserException do
      Fail('Mixed array/non-array values should be allowed according to TOML spec');
  end;
end;


procedure TTOMLTestCase.Test68_KeyValidation;
var
  Data: TTOMLTable;
  Value, SubValue: TTOMLValue;
begin
  // Test 1: Valid Dotted Key
  try
    Data := ParseTOML('valid.key = "value"');
    try
      AssertTrue('valid table exists', Data.TryGetValue('valid', Value));
      AssertTrue('valid.key exists', Value.AsTable.TryGetValue('key', SubValue));
      AssertEquals('valid.key value', 'value', SubValue.AsString);
    finally
      Data.Free;
    end;
  except
    on E: ETOMLParserException do
      Fail('Valid dotted key should be allowed');
  end;
  
  // Test 2: Quoted Key with Dots
  try
    Data := ParseTOML('valid."dotted.key" = "value"');
    try
      AssertTrue('valid table exists', Data.TryGetValue('valid', Value));
      AssertTrue('Quoted dotted component exists',
        Value.AsTable.TryGetValue('dotted.key', SubValue));
      AssertEquals('Quoted dotted component value', 'value', SubValue.AsString);
    finally
      Data.Free;
    end;
  except
    on E: ETOMLParserException do
      Fail('Quoted key containing dots should be allowed');
  end;
  
  // Test 3: Invalid Key with Empty Component
  try
    Data := ParseTOML('invalid. = "value"');
    FreeAndNil(Data);
    Fail('Empty key component should not be allowed');
  except
    on E: ETOMLParserException do
      ; // Test passes
  end;
  
  // Test 4: Invalid Key with Double Dots
  try
    Data := ParseTOML('invalid..key = "value"');
    FreeAndNil(Data);
    Fail('Double dots in key should not be allowed');
  except
    on E: ETOMLParserException do
      ; // Test passes
  end;
end;

procedure TTOMLTestCase.Test69_TableArrayNesting;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
  Fruits: TTOMLArray;
  FruitTable: TTOMLTable;
begin
  TOML := '[[fruits]]' + LineEnding +
          'name = "apple"' + LineEnding +
          'varieties = { name = "red delicious", color = "red" }' + LineEnding +
          '' + LineEnding +
          '[[fruits]]' + LineEnding +
          'name = "banana"' + LineEnding +
          'varieties = { name = "plantain", color = "yellow" }';
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Fruits array exists', Doc.TryGetValue('fruits', Value));
    Fruits := Value.AsArray;
    AssertEquals('Fruits count', 2, Fruits.Count);
    
    // First fruit
    FruitTable := Fruits.Items[0].AsTable;
    AssertTrue('First fruit name exists', FruitTable.TryGetValue('name', Value));
    AssertEquals('First fruit name', 'apple', Value.AsString);
    
    AssertTrue('First fruit varieties exist', FruitTable.TryGetValue('varieties', Value));
    AssertTrue('First variety name exists', Value.AsTable.TryGetValue('name', Value));
    AssertEquals('First variety name', 'red delicious', Value.AsString);
    
    // Second fruit
    FruitTable := Fruits.Items[1].AsTable;
    AssertTrue('Second fruit name exists', FruitTable.TryGetValue('name', Value));
    AssertEquals('Second fruit name', 'banana', Value.AsString);
    
    AssertTrue('Second fruit varieties exist', FruitTable.TryGetValue('varieties', Value));
    AssertTrue('Second variety name exists', Value.AsTable.TryGetValue('name', Value));
    AssertEquals('Second variety name', 'plantain', Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test69_1_ArrayOfTablesWithSubtables;
var
  TOML: string;
  Doc: TTOMLTable;
  Value, SubValue: TTOMLValue;
  Fruits, Varieties: TTOMLArray;
  FruitTable, PhysicalTable: TTOMLTable;
begin
  TOML := '[[fruits]]' + LineEnding +
          'name = "apple"' + LineEnding +
          '[fruits.physical]' + LineEnding +
          'color = "red"' + LineEnding +
          'shape = "round"' + LineEnding +
          '[[fruits.varieties]]' + LineEnding +
          'name = "red delicious"' + LineEnding +
          '[[fruits.varieties]]' + LineEnding +
          'name = "granny smith"' + LineEnding +
          '[[fruits]]' + LineEnding +
          'name = "banana"' + LineEnding +
          '[[fruits.varieties]]' + LineEnding +
          'name = "plantain"';
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Fruits array exists', Doc.TryGetValue('fruits', Value));
    Fruits := Value.AsArray;
    AssertEquals('Fruits count', 2, Fruits.Count);
    
    FruitTable := Fruits.Items[0].AsTable;
    AssertTrue('First fruit name exists', FruitTable.TryGetValue('name', Value));
    AssertEquals('First fruit name', 'apple', Value.AsString);
    
    AssertTrue('Physical exists', FruitTable.TryGetValue('physical', Value));
    PhysicalTable := Value.AsTable;
    AssertTrue('Physical color exists', PhysicalTable.TryGetValue('color', SubValue));
    AssertEquals('Physical color', 'red', SubValue.AsString);
    AssertTrue('Physical shape exists', PhysicalTable.TryGetValue('shape', SubValue));
    AssertEquals('Physical shape', 'round', SubValue.AsString);
    
    AssertTrue('Varieties exists', FruitTable.TryGetValue('varieties', Value));
    Varieties := Value.AsArray;
    AssertEquals('Varieties count', 2, Varieties.Count);
    AssertTrue('First variety name exists', Varieties.Items[0].AsTable.TryGetValue('name', SubValue));
    AssertEquals('First variety name', 'red delicious', SubValue.AsString);
    AssertTrue('Second variety name exists', Varieties.Items[1].AsTable.TryGetValue('name', SubValue));
    AssertEquals('Second variety name', 'granny smith', SubValue.AsString);
    
    FruitTable := Fruits.Items[1].AsTable;
    AssertTrue('Second fruit name exists', FruitTable.TryGetValue('name', Value));
    AssertEquals('Second fruit name', 'banana', Value.AsString);
    
    AssertTrue('Second fruit varieties exist', FruitTable.TryGetValue('varieties', Value));
    Varieties := Value.AsArray;
    AssertEquals('Second varieties count', 1, Varieties.Count);
    AssertTrue('Second fruit variety name exists', Varieties.Items[0].AsTable.TryGetValue('name', SubValue));
    AssertEquals('Second fruit variety name', 'plantain', SubValue.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test70_ComplexKeys;
var
  TOML: string;
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  TOML := 'simple = "value"' + LineEnding +
          '"quoted.key" = "value"' + LineEnding +
          '[server]' + LineEnding +
          '"127.0.0.1" = "localhost"' + LineEnding +
          '[color]' + LineEnding +
          'red = "#ff0000"' + LineEnding +
          '[literal]' + LineEnding +
          'key = "value"';
  Doc := ParseTOML(TOML);
  try
    AssertTrue('Simple key exists', Doc.TryGetValue('simple', Value));
    AssertEquals('Simple key value', 'value', Value.AsString);
    
    AssertTrue('Quoted key exists', Doc.TryGetValue('quoted.key', Value));
    AssertEquals('Quoted key value', 'value', Value.AsString);
    
    AssertTrue('Server table exists', Doc.TryGetValue('server', Value));
    AssertTrue('IP address key exists', Value.AsTable.TryGetValue('127.0.0.1', Value));
    AssertEquals('IP address value', 'localhost', Value.AsString);
    
    AssertTrue('Color table exists', Doc.TryGetValue('color', Value));
    AssertTrue('Color red exists', Value.AsTable.TryGetValue('red', Value));
    AssertEquals('Color red value', '#ff0000', Value.AsString);
    
    AssertTrue('Literal key exists', Doc.TryGetValue('literal', Value));
    AssertTrue('Literal subkey exists', Value.AsTable.TryGetValue('key', Value));
    AssertEquals('Literal key value', 'value', Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test71_HierarchicalNestedTable;
var
  Doc: TTOMLTable;
  DogTable, TatterTable, ManTable: TTOMLTable;
  Value, SubValue, SubSubValue, NameValue: TTOMLValue;
  SerializedTOML: string;
  ParsedDoc: TTOMLTable;
begin
  // Create a three-level hierarchical path: dog.tatter.man
  Doc := TTOMLTable.Create;
  try
    // Create the leaf table (man) first
    ManTable := TTOMLTable.Create;
    ManTable.Add('name', TTOMLString.Create('Rex'));
    
    // Create the middle table (tatter) and add man to it
    TatterTable := TTOMLTable.Create;
    TatterTable.Add('man', ManTable);
    
    // Create the top-level table (dog) and add tatter to it
    DogTable := TTOMLTable.Create;
    DogTable.Add('tatter', TatterTable);
    
    // Add dog to the root document
    Doc.Add('dog', DogTable);
    
    // Serialize to TOML format
    SerializedTOML := SerializeTOML(Doc);
    
    // Verify hierarchical format is used correctly (no quotes)
    AssertTrue('Serialized TOML has [dog.tatter.man] section', 
      Pos('[dog.tatter.man]', SerializedTOML) > 0);
      
    // Make sure it doesn't have quotes around components
    AssertEquals('No quoted sections should be present', 
      0, Pos('"tatter"', SerializedTOML));
    
    // Parse the serialized output to verify round-trip
    ParsedDoc := ParseTOML(SerializedTOML);
    try
      // Verify we can access all levels through nested lookups
      AssertTrue('Root has dog table', 
        ParsedDoc.TryGetValue('dog', Value));
      AssertTrue('Dog has tatter table', 
        Value.AsTable.TryGetValue('tatter', SubValue));
      AssertTrue('Tatter has man table', 
        SubValue.AsTable.TryGetValue('man', SubSubValue));
      AssertTrue('Man has name field', 
        SubSubValue.AsTable.TryGetValue('name', NameValue));
      AssertEquals('Name is Rex', 'Rex', NameValue.AsString);
        
      // Verify the hierarchical structure was preserved
      // Note: Direct dot notation access may not be supported by the parser
      // Instead, verify through the nested structure which we've already confirmed works
      AssertTrue('Hierarchical structure was preserved correctly',
        ParsedDoc.TryGetValue('dog', Value) and
        Value.AsTable.TryGetValue('tatter', SubValue) and
        SubValue.AsTable.TryGetValue('man', SubSubValue) and
        SubSubValue.AsTable.TryGetValue('name', NameValue) and
        (NameValue.AsString = 'Rex'));
    finally
      ParsedDoc.Free;
    end;
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test72_LiteralDottedKeyTable;
var
  Doc: TTOMLTable;
  DogTable, ManTable: TTOMLTable; 
  Value, SubValue: TTOMLValue;
  SerializedTOML: string;
  ParsedDoc: TTOMLTable;
begin
  // Create a table with a literal dotted key: dog."tatter.man"
  Doc := TTOMLTable.Create;
  try
    // Create a table to be the value of the dotted key
    ManTable := TTOMLTable.Create;
    ManTable.Add('name', TTOMLString.Create('Spot'));
    
    // Create parent table
    DogTable := TTOMLTable.Create;
    // Add with a literal dotted key
    DogTable.Add('tatter.man', ManTable);
    
    // Add to the root document
    Doc.Add('dog', DogTable);
    
    // Serialize to TOML format
    SerializedTOML := SerializeTOML(Doc);
    
    // Verify dotted key is properly quoted
    AssertTrue('Serialized TOML has [dog."tatter.man"] section', 
      Pos('[dog."tatter.man"]', SerializedTOML) > 0);
    
    // Parse the serialized output to verify round-trip
    ParsedDoc := ParseTOML(SerializedTOML);
    try
      // Verify we can access the tables correctly
      AssertTrue('Root has dog table', 
        ParsedDoc.TryGetValue('dog', Value));
      AssertTrue('Dog has tatter.man table', 
        Value.AsTable.TryGetValue('tatter.man', SubValue));
      AssertTrue('tatter.man has name field', 
        SubValue.AsTable.TryGetValue('name', Value));
      AssertEquals('Name is Spot', 'Spot', Value.AsString);
    finally
      ParsedDoc.Free;
    end;
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test73_ArrayTrailingComma;
var
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  Doc := ParseTOML('values = [1, 2,]');
  try
    AssertTrue('Array exists', Doc.TryGetValue('values', Value));
    AssertEquals('Trailing comma does not add an item', 2, Value.AsArray.Count);
    AssertEquals('First item', 1, Value.AsArray.Items[0].AsInteger);
    AssertEquals('Second item', 2, Value.AsArray.Items[1].AsInteger);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test74_DateTimeKindsAndRawValues;
var
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  Doc := ParseTOML(
    'offset = 1979-05-27T07:32:00-07:30' + LineEnding +
    'local_datetime = 1979-05-27 07:32:00' + LineEnding +
    'local_date = 1979-05-27' + LineEnding +
    'local_time = 07:32:00');
  try
    AssertTrue('Offset datetime exists', Doc.TryGetValue('offset', Value));
    AssertEquals('Offset datetime kind', Ord(tdtOffsetDateTime),
      Ord(TTOMLDateTime(Value).Kind));
    AssertEquals('Offset datetime raw value', '1979-05-27T07:32:00-07:30',
      TTOMLDateTime(Value).RawValue);

    AssertTrue('Local datetime exists', Doc.TryGetValue('local_datetime', Value));
    AssertEquals('Local datetime kind', Ord(tdtLocalDateTime),
      Ord(TTOMLDateTime(Value).Kind));

    AssertTrue('Local date exists', Doc.TryGetValue('local_date', Value));
    AssertEquals('Local date kind', Ord(tdtLocalDate),
      Ord(TTOMLDateTime(Value).Kind));

    AssertTrue('Local time exists', Doc.TryGetValue('local_time', Value));
    AssertEquals('Local time kind', Ord(tdtLocalTime),
      Ord(TTOMLDateTime(Value).Kind));
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test75_DottedKeysCreateNestedTables;
var
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  Doc := ParseTOML(
    'fruit.apple.color = "red"' + LineEnding +
    'fruit."apple.type".name = "gala"');
  try
    AssertTrue('Fruit table exists', Doc.TryGetValue('fruit', Value));
    AssertTrue('Apple table exists', Value.AsTable.TryGetValue('apple', Value));
    AssertTrue('Color exists', Value.AsTable.TryGetValue('color', Value));
    AssertEquals('Color value', 'red', Value.AsString);

    AssertTrue('Fruit table still exists', Doc.TryGetValue('fruit', Value));
    AssertTrue('Quoted component remains literal',
      Value.AsTable.TryGetValue('apple.type', Value));
    AssertTrue('Name exists', Value.AsTable.TryGetValue('name', Value));
    AssertEquals('Name value', 'gala', Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test76_StrictLexicalRejections;
const
  InvalidDocuments: array[0..4] of string = (
    'key = TRUE',
    'key = +0x1',
    'key = 0X1',
    'key = "unterminated',
    'key = true' + #13 + 'next = false'
  );
var
  I: Integer;
  Doc: TTOMLTable;
begin
  for I := Low(InvalidDocuments) to High(InvalidDocuments) do
  begin
    Doc := nil;
    try
      Doc := ParseTOML(InvalidDocuments[I]);
      Doc.Free;
      Doc := nil;
      Fail('Invalid TOML was accepted: ' + InvalidDocuments[I]);
    except
      on E: ETOMLParserException do
        Doc.Free;
    end;
  end;
end;

procedure TTOMLTestCase.Test77_DateTimeSerializationPreservesOffset;
var
  Doc: TTOMLTable;
  Serialized: string;
begin
  Doc := ParseTOML(
    'offset = 1979-05-27t07:32:00-07:30' + LineEnding +
    'utc = 1979-05-27t07:32:00z');
  try
    Serialized := SerializeTOML(Doc);
    AssertTrue('Numeric offset is preserved',
      Pos('offset = 1979-05-27T07:32:00-07:30', Serialized) > 0);
    AssertTrue('Lowercase datetime markers are normalized',
      Pos('utc = 1979-05-27T07:32:00Z', Serialized) > 0);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test78_BareKeyForms;
var
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  Doc := ParseTOML(
    '000111 = "leading"' + LineEnding +
    '10e3 = "not a float"' + LineEnding +
    '34-11 = 23' + LineEnding +
    '-key = 7' + LineEnding +
    '_ = false');
  try
    AssertTrue('Leading-zero bare key exists', Doc.TryGetValue('000111', Value));
    AssertEquals('Leading-zero bare key value', 'leading', Value.AsString);
    AssertTrue('Exponent-like bare key exists', Doc.TryGetValue('10e3', Value));
    AssertEquals('Exponent-like key remains a string key', 'not a float', Value.AsString);
    AssertTrue('Dashed numeric key exists', Doc.TryGetValue('34-11', Value));
    AssertEquals('Dashed numeric key value', 23, Value.AsInteger);
    AssertTrue('Dash-prefixed key exists', Doc.TryGetValue('-key', Value));
    AssertEquals('Dash-prefixed key value', 7, Value.AsInteger);
    AssertTrue('Underscore key exists', Doc.TryGetValue('_', Value));
    AssertFalse('Underscore key value', Value.AsBoolean);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test79_NumericDottedKeys;
var
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  Doc := ParseTOML(
    '1.2 = true' + LineEnding +
    '3.14159 = "pi"');
  try
    AssertTrue('Numeric parent key exists', Doc.TryGetValue('1', Value));
    AssertTrue('Numeric child key exists', Value.AsTable.TryGetValue('2', Value));
    AssertTrue('Numeric dotted key value', Value.AsBoolean);

    AssertTrue('Pi parent key exists', Doc.TryGetValue('3', Value));
    AssertTrue('Pi child key exists', Value.AsTable.TryGetValue('14159', Value));
    AssertEquals('Pi dotted key value', 'pi', Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test80_DateLikeKeys;
var
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  Doc := ParseTOML(
    '2001-02-03 = 1' + LineEnding +
    'a.2001-02-08 = 7' + LineEnding +
    '[2002-01-02.2024-01-03]' + LineEnding +
    'k = 11');
  try
    AssertTrue('Date-like bare key exists', Doc.TryGetValue('2001-02-03', Value));
    AssertEquals('Date-like bare key value', 1, Value.AsInteger);
    AssertTrue('Dotted key parent exists', Doc.TryGetValue('a', Value));
    AssertTrue('Date-like dotted component exists',
      Value.AsTable.TryGetValue('2001-02-08', Value));
    AssertEquals('Date-like dotted key value', 7, Value.AsInteger);
    AssertTrue('Date-like table exists', Doc.TryGetValue('2002-01-02', Value));
    AssertTrue('Nested date-like table exists',
      Value.AsTable.TryGetValue('2024-01-03', Value));
    AssertTrue('Nested table value exists', Value.AsTable.TryGetValue('k', Value));
    AssertEquals('Nested table value', 11, Value.AsInteger);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test81_TableNameForms;
var
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  Doc := ParseTOML(
    '[a.b.c]' + LineEnding +
    'key = 1' + LineEnding +
    '[a."b.c"]' + LineEnding +
    'key = 2' + LineEnding +
    '[x.1.2]' + LineEnding +
    'key = 8');
  try
    AssertTrue('Table a exists', Doc.TryGetValue('a', Value));
    AssertTrue('Table a.b exists', Value.AsTable.TryGetValue('b', Value));
    AssertTrue('Table a.b.c exists', Value.AsTable.TryGetValue('c', Value));
    AssertTrue('Table a.b.c value exists', Value.AsTable.TryGetValue('key', Value));
    AssertEquals('Table a.b.c value', 1, Value.AsInteger);

    AssertTrue('Table a still exists', Doc.TryGetValue('a', Value));
    AssertTrue('Quoted table component remains literal',
      Value.AsTable.TryGetValue('b.c', Value));
    AssertTrue('Quoted table value exists', Value.AsTable.TryGetValue('key', Value));
    AssertEquals('Quoted table value', 2, Value.AsInteger);

    AssertTrue('Table x exists', Doc.TryGetValue('x', Value));
    AssertTrue('Numeric table component 1 exists', Value.AsTable.TryGetValue('1', Value));
    AssertTrue('Numeric table component 2 exists', Value.AsTable.TryGetValue('2', Value));
    AssertTrue('Numeric table value exists', Value.AsTable.TryGetValue('key', Value));
    AssertEquals('Numeric table value', 8, Value.AsInteger);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test82_RejectMultilineKeys;
var
  InvalidDocuments: array[0..3] of string;
  I: Integer;
  Doc: TTOMLTable;
begin
  InvalidDocuments[0] := '"""key""" = 1';
  InvalidDocuments[1] := StringOfChar('''', 3) + 'key' +
    StringOfChar('''', 3) + ' = 1';
  InvalidDocuments[2] := '["""table"""]' + LineEnding + 'key = 1';
  InvalidDocuments[3] := '[' + StringOfChar('''', 3) + 'table' +
    StringOfChar('''', 3) + ']' + LineEnding + 'key = 1';

  for I := Low(InvalidDocuments) to High(InvalidDocuments) do
  begin
    Doc := nil;
    try
      Doc := ParseTOML(InvalidDocuments[I]);
      FreeAndNil(Doc);
      Fail('Multiline key was accepted: ' + InvalidDocuments[I]);
    except
      on E: ETOMLParserException do
        Doc.Free;
    end;
  end;
end;

procedure TTOMLTestCase.Test83_RejectMissingKeyValueLineBreak;
const
  InvalidDocuments: array[0..2] of string = (
    'a = 1 b = 2',
    '0=0r=false',
    '[table] key = 1'
  );
var
  I: Integer;
  Doc: TTOMLTable;
begin
  for I := Low(InvalidDocuments) to High(InvalidDocuments) do
  begin
    Doc := nil;
    try
      Doc := ParseTOML(InvalidDocuments[I]);
      FreeAndNil(Doc);
      Fail('Missing line break was accepted: ' + InvalidDocuments[I]);
    except
      on E: ETOMLParserException do
        Doc.Free;
    end;
  end;
end;

procedure TTOMLTestCase.Test84_KeySerializationRoundTrip;
var
  Doc, RoundTrip: TTOMLTable;
  Serialized: string;
  Value: TTOMLValue;
begin
  Doc := ParseTOML(
    '000111 = "leading"' + LineEnding +
    '1.2 = true' + LineEnding +
    'quoted."dotted.key" = 42');
  try
    Serialized := SerializeTOML(Doc);
    RoundTrip := ParseTOML(Serialized);
    try
      AssertTrue('Round-trip leading-zero key exists',
        RoundTrip.TryGetValue('000111', Value));
      AssertEquals('Round-trip leading-zero key value', 'leading', Value.AsString);
      AssertTrue('Round-trip numeric parent exists', RoundTrip.TryGetValue('1', Value));
      AssertTrue('Round-trip numeric child exists', Value.AsTable.TryGetValue('2', Value));
      AssertTrue('Round-trip numeric value', Value.AsBoolean);
      AssertTrue('Round-trip quoted parent exists',
        RoundTrip.TryGetValue('quoted', Value));
      AssertTrue('Round-trip literal dotted key exists',
        Value.AsTable.TryGetValue('dotted.key', Value));
      AssertEquals('Round-trip literal dotted key value', 42, Value.AsInteger);
    finally
      RoundTrip.Free;
    end;
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.AssertRejected(const ADocument: string);
var
  Doc: TTOMLTable;
begin
  Doc := nil;
  try
    Doc := ParseTOML(ADocument);
    FreeAndNil(Doc);
    Fail('Invalid document was accepted: ' + ADocument);
  except
    on E: ETOMLParserException do
      ; // expected
  end;
end;

function TTOMLTestCase.Join(const ALines: array of string): string;
var
  I: Integer;
begin
  Result := '';
  for I := Low(ALines) to High(ALines) do
    Result := Result + ALines[I] + LineEnding;
end;

procedure TTOMLTestCase.Test85_EscapeAndHexEscapes;
var
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  Doc := ParseTOML(Join([
    'esc = "\e[0m"',
    'hex = "\x41\x7a\xe9\x00"',
    'multi = """',
    '\x20\e\x41"""',
    'literal = ''\e\x41''']));
  try
    AssertTrue('esc exists', Doc.TryGetValue('esc', Value));
    AssertEquals('\e is U+001B', #27'[0m', Value.AsString);
    AssertTrue('hex exists', Doc.TryGetValue('hex', Value));
    AssertEquals('\xHH maps to U+00HH', 'Az'#$C3#$A9#0, Value.AsString);
    AssertTrue('multi exists', Doc.TryGetValue('multi', Value));
    AssertEquals('Escapes work in multiline basic strings', ' '#27'A', Value.AsString);
    AssertTrue('literal exists', Doc.TryGetValue('literal', Value));
    AssertEquals('Literal strings keep escapes verbatim', '\e\x41', Value.AsString);
  finally
    Doc.Free;
  end;

  AssertRejected('s = "\x4"');
  AssertRejected('s = "\xZZ"');
  AssertRejected('s = "\X41"');
  AssertRejected('s = "\E"');
end;

procedure TTOMLTestCase.Test86_OptionalSeconds;
var
  Doc, RoundTrip: TTOMLTable;
  Value: TTOMLValue;
  Serialized: string;
begin
  Doc := ParseTOML(Join([
    'lt = 07:32',
    'ldt = 1979-05-27T07:32',
    'odt = 1979-05-27 07:32Z',
    'odt2 = 1979-05-27 07:32-07:00',
    'full = 07:32:15.5']));
  try
    AssertTrue('lt exists', Doc.TryGetValue('lt', Value));
    AssertTrue('lt is a local time', TTOMLDateTime(Value).Kind = tdtLocalTime);
    AssertEquals('lt value', '07:32:00', FormatDateTime('hh:nn:ss', Value.AsDateTime));
    AssertTrue('ldt exists', Doc.TryGetValue('ldt', Value));
    AssertTrue('ldt is a local datetime', TTOMLDateTime(Value).Kind = tdtLocalDateTime);
    AssertTrue('odt exists', Doc.TryGetValue('odt', Value));
    AssertTrue('odt is an offset datetime', TTOMLDateTime(Value).Kind = tdtOffsetDateTime);
    AssertTrue('odt2 exists', Doc.TryGetValue('odt2', Value));
    AssertTrue('odt2 is an offset datetime', TTOMLDateTime(Value).Kind = tdtOffsetDateTime);
    AssertTrue('full exists', Doc.TryGetValue('full', Value));
    AssertEquals('Seconds are still parsed', '07:32:15',
      FormatDateTime('hh:nn:ss', Value.AsDateTime));

    // Output always carries seconds so TOML 1.0 readers accept it.
    Serialized := SerializeTOML(Doc);
    AssertTrue('Serialized local time has seconds', Pos('lt = 07:32:00', Serialized) > 0);
    AssertTrue('Serialized local datetime has seconds',
      Pos('ldt = 1979-05-27T07:32:00', Serialized) > 0);
    AssertTrue('Serialized offset datetime has seconds',
      Pos('odt = 1979-05-27T07:32:00Z', Serialized) > 0);
    AssertTrue('Serialized offset datetime keeps its offset',
      Pos('odt2 = 1979-05-27T07:32:00-07:00', Serialized) > 0);
    RoundTrip := ParseTOML(Serialized);
    RoundTrip.Free;
  finally
    Doc.Free;
  end;

  AssertRejected('t = 07:32.5');
  AssertRejected('t = 07:');
  AssertRejected('t = 07:32:');
  AssertRejected('t = 1979-05-27T07:32.5');
end;

procedure TTOMLTestCase.Test87_LocalDateBeforeComment;
var
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  Doc := ParseTOML(Join([
    'd = 1979-05-27 # Comment',
    'a = [1979-05-27 ]']));
  try
    AssertTrue('d exists', Doc.TryGetValue('d', Value));
    AssertTrue('d is a local date', TTOMLDateTime(Value).Kind = tdtLocalDate);
    AssertTrue('a exists', Doc.TryGetValue('a', Value));
    AssertEquals('Array holds the date', 1, Value.AsArray.Count);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test88_InlineTableNewlinesAndTrailingComma;
var
  Doc: TTOMLTable;
  Value, Inner: TTOMLValue;
begin
  Doc := ParseTOML(Join([
    'trailing = { a = 1, }',
    'empty = {',
    '}',
    'person = { # leading comment',
    '  name = "Ada", # after value',
    '  tags = [',
    '    "x",',
    '    "y",',
    '  ],',
    '  address = {',
    '    city = "London",',
    '  },',
    '  dotted.key = true',
    '  , last = 1',
    '}',
    'after = 5',
    'list = [ { n = 1, }, { n = 2,',
    '} ]']));
  try
    AssertTrue('trailing exists', Doc.TryGetValue('trailing', Value));
    AssertEquals('Trailing comma keeps the entry', 1, Value.AsTable.Items.Count);
    AssertTrue('empty exists', Doc.TryGetValue('empty', Value));
    AssertEquals('Empty multi-line inline table', 0, Value.AsTable.Items.Count);
    AssertTrue('person exists', Doc.TryGetValue('person', Value));
    AssertEquals('person entries', 5, Value.AsTable.Items.Count);
    AssertTrue('name exists', Value.AsTable.TryGetValue('name', Inner));
    AssertEquals('name value', 'Ada', Inner.AsString);
    AssertTrue('tags exists', Value.AsTable.TryGetValue('tags', Inner));
    AssertEquals('tags count', 2, Inner.AsArray.Count);
    AssertTrue('address exists', Value.AsTable.TryGetValue('address', Inner));
    AssertTrue('city exists', Inner.AsTable.TryGetValue('city', Inner));
    AssertEquals('city value', 'London', Inner.AsString);
    AssertTrue('Key after the table is still parsed', Doc.TryGetValue('after', Value));
    AssertEquals('after value', 5, Value.AsInteger);
    AssertTrue('list exists', Doc.TryGetValue('list', Value));
    AssertEquals('Inline tables in arrays', 2, Value.AsArray.Count);
  finally
    Doc.Free;
  end;

  AssertRejected('t = { , }');
  AssertRejected('t = { a = 1,, }');
  AssertRejected('t = { a = 1 b = 2 }');
  AssertRejected('t = { a = 1');
  AssertRejected('t = { a = }');
end;

procedure TTOMLTestCase.Test89_TableRedefinitionRejected;
begin
  AssertRejected(Join(['[a]', 'b = 1', '[a]', 'c = 2']));
  AssertRejected(Join(['[a.b]', '[a]', '[a]']));
  AssertRejected(Join(['[a]', 'b.c = 1', '[a.b]']));
  AssertRejected(Join(['[fruit]', 'apple.color = "red"', '[fruit.apple]']));
  AssertRejected(Join(['[fruit]', 'apple.taste.sweet = true', '[fruit.apple.taste]']));
  AssertRejected(Join(['a = {}', '[a.b]']));
  AssertRejected(Join(['a = { b = 1 }', '[a]']));
  AssertRejected(Join(['a = [{ b = 1 }]', '[a.c]']));
  AssertRejected(Join(['a = [{ b = 1 }]', '[[a]]']));
  AssertRejected(Join(['a = [1]', '[a]']));
  AssertRejected(Join(['[[a]]', '[a]']));
  AssertRejected(Join(['[a]', 'b = 1', '[a.b]']));
  AssertRejected(Join(['[product]', 'type = { name = "Nail" }', 'type.edible = false']));
  AssertRejected(Join(['a.b = 1', 'a.b.c = 2']));
  AssertRejected(Join(['[a]', 'b.c = 1', '[x]', '[a]']));
  AssertRejected(Join(['[a]', 'x.y = 1', '[[b]]', '[a]']));
  AssertRejected(Join(['a = { b.c = 1, b = 2 }']));
end;

procedure TTOMLTestCase.Test90_TableDefinitionValidForms;
var
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  // A super-table may be defined after its sub-tables.
  Doc := ParseTOML(Join(['[a.b.c]', 'x = 1', '[a]', 'y = 2', '[a.b]', 'z = 3']));
  try
    AssertTrue('a exists', Doc.TryGetValue('a', Value));
    AssertEquals('a has y and b', 2, Value.AsTable.Items.Count);
  finally
    Doc.Free;
  end;

  // Sub-tables and arrays of tables may hang off a dotted-key table.
  Doc := ParseTOML(Join([
    '[fruit]', 'apple.color = "red"', 'apple.taste.sweet = true',
    '[fruit.apple.texture]', 'smooth = true',
    '[[fruit.apple.seeds]]', 'size = 2',
    '[[fruit.apple.seeds]]', 'size = 3']));
  try
    AssertTrue('fruit exists', Doc.TryGetValue('fruit', Value));
    AssertTrue('apple exists', Value.AsTable.TryGetValue('apple', Value));
    AssertEquals('apple members', 4, Value.AsTable.Items.Count);
  finally
    Doc.Free;
  end;

  // Dotted keys may keep extending their own table within one section.
  Doc := ParseTOML(Join(['a.b.c = 1', 'a.b.d = 2', 'a.e = 3', '[t]', 'a.b = 1']));
  try
    AssertTrue('a exists', Doc.TryGetValue('a', Value));
    AssertEquals('a members', 2, Value.AsTable.Items.Count);
  finally
    Doc.Free;
  end;

  // Every [[array]] element starts with a clean slate.
  Doc := ParseTOML(Join([
    '[[a]]', 'x.y = 1', '[a.sub]', 'k = 1',
    '[[a]]', 'x.y = 2', '[a.sub]', 'k = 2']));
  try
    AssertTrue('a exists', Doc.TryGetValue('a', Value));
    AssertEquals('Two array elements', 2, Value.AsArray.Count);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test91_MultilineStringQuoteRuns;
var
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  Doc := ParseTOML(Join([
    'one = """"one quote""""',
    'two = """""two quotes"""""',
    'lit_one = ''''''''one quote''''''''',
    'lit_two = ''''''''''two quotes''''''''''',
    'mix = """ ""x"" """']));
  try
    AssertTrue('one exists', Doc.TryGetValue('one', Value));
    AssertEquals('one', '"one quote"', Value.AsString);
    AssertTrue('two exists', Doc.TryGetValue('two', Value));
    AssertEquals('two', '""two quotes""', Value.AsString);
    AssertTrue('lit_one exists', Doc.TryGetValue('lit_one', Value));
    AssertEquals('lit_one', '''one quote''', Value.AsString);
    AssertTrue('lit_two exists', Doc.TryGetValue('lit_two', Value));
    AssertEquals('lit_two', '''''two quotes''''', Value.AsString);
    AssertTrue('mix exists', Doc.TryGetValue('mix', Value));
    AssertEquals('mix', ' ""x"" ', Value.AsString);
  finally
    Doc.Free;
  end;

  AssertRejected('s = """a""""""');
  AssertRejected('s = """a"""""""');
end;

procedure TTOMLTestCase.Test92_BareCarriageReturnRejected;
begin
  AssertRejected('s = """a' + #13 + 'b"""');
  AssertRejected('s = ''''''a' + #13 + 'b''''''');
  AssertRejected('s = """a \' + #13 + 'b"""');
  AssertRejected('# comment' + #13 + 'a = 1');
end;

procedure TTOMLTestCase.Test93_RejectInvalidUTF8;
var
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  AssertRejected('s = "' + #$C3 + '"');                 // truncated sequence
  AssertRejected('s = "' + #$80 + '"');                  // stray continuation byte
  AssertRejected('s = "' + #$C0#$AF + '"');              // overlong
  AssertRejected('s = "' + #$ED#$A0#$80 + '"');          // UTF-16 surrogate
  AssertRejected('s = "' + #$F4#$90#$80#$80 + '"');      // above U+10FFFF
  AssertRejected('# ' + #$FF + LineEnding + 'a = 1');    // invalid byte in comment

  // Well-formed UTF-8, with and without a byte order mark.
  Doc := ParseTOML(#$EF#$BB#$BF + 's = "' + #$C3#$A9#$E2#$82#$AC#$F0#$9F#$98#$80 + '"');
  try
    AssertTrue('s exists', Doc.TryGetValue('s', Value));
    AssertEquals('UTF-8 value', #$C3#$A9#$E2#$82#$AC#$F0#$9F#$98#$80, Value.AsString);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test94_Int64Boundaries;
var
  Doc: TTOMLTable;
  Value: TTOMLValue;
begin
  Doc := ParseTOML(Join([
    'max = 9223372036854775807',
    'min = -9223372036854775808',
    'neg = -42',
    'pos = +42']));
  try
    AssertTrue('max exists', Doc.TryGetValue('max', Value));
    AssertEquals('max', High(Int64), Value.AsInteger);
    AssertTrue('min exists', Doc.TryGetValue('min', Value));
    AssertEquals('min', Low(Int64), Value.AsInteger);
    AssertTrue('neg exists', Doc.TryGetValue('neg', Value));
    AssertEquals('neg', -42, Value.AsInteger);
    AssertTrue('pos exists', Doc.TryGetValue('pos', Value));
    AssertEquals('pos', 42, Value.AsInteger);
  finally
    Doc.Free;
  end;

  AssertRejected('i = 9223372036854775808');
  AssertRejected('i = -9223372036854775809');

  // Other bases have the same upper limit; they must not wrap to negative.
  Doc := ParseTOML(Join([
    'hex = 0x7FFFFFFFFFFFFFFF',
    'oct = 0o777777777777777777777',
    'bin = 0b' + StringOfChar('1', 63),
    'padded = 0x00000000000000000001']));
  try
    AssertEquals('hex max', High(Int64), Doc.GetInteger(['hex'], 0));
    AssertEquals('oct max', High(Int64), Doc.GetInteger(['oct'], 0));
    AssertEquals('bin max', High(Int64), Doc.GetInteger(['bin'], 0));
    AssertEquals('leading zeros', 1, Doc.GetInteger(['padded'], 0));
  finally
    Doc.Free;
  end;

  AssertRejected('i = 0x8000000000000000');
  AssertRejected('i = 0xFFFFFFFFFFFFFFFF');
  AssertRejected('i = 0x10000000000000000');
  AssertRejected('i = 0o1000000000000000000000');
  AssertRejected('i = 0o1777777777777777777777');
  AssertRejected('i = 0o2000000000000000000000');
  AssertRejected('i = 0o7777777777777777777777');
  AssertRejected('i = 0b1' + StringOfChar('0', 63));
  AssertRejected('i = 0b1' + StringOfChar('0', 64));
end;

procedure TTOMLTestCase.Test95_ArrayOfTablesBracketsMustBeAdjacent;
begin
  AssertRejected(Join(['[ [table]]', 'a = 1']));
  AssertRejected(Join(['[[table] ]', 'a = 1']));
end;

procedure TTOMLTestCase.Test96_SerializerEscapesDelete;
var
  Doc, RoundTrip: TTOMLTable;
  Serialized: string;
  Value: TTOMLValue;
begin
  Doc := ParseTOML(Join(['s = "a\x7fb"', '"k\x7f" = 1']));
  try
    Serialized := SerializeTOML(Doc);
    AssertEquals('DEL is never written raw', 0, Pos(#127, Serialized));
    RoundTrip := ParseTOML(Serialized);
    try
      AssertTrue('s survives', RoundTrip.TryGetValue('s', Value));
      AssertEquals('s value', 'a'#127'b', Value.AsString);
      AssertTrue('key survives', RoundTrip.TryGetValue('k'#127, Value));
    finally
      RoundTrip.Free;
    end;
  finally
    Doc.Free;
  end;
end;

function SerializeSingle(const AKey: string; AValue: TTOMLValue): string;
var
  Table: TTOMLTable;
begin
  Table := TOMLTable;
  try
    Table.Add(AKey, AValue);
    Result := SerializeTOML(Table);
  finally
    Table.Free;
  end;
end;

function RoundTrip(const ADocument: string): string;
var
  Doc: TTOMLTable;
begin
  Doc := ParseTOML(ADocument);
  try
    Result := SerializeTOML(Doc);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test97_TableKeepsInsertionOrder;
var
  Table: TTOMLTable;
  Pair: TTOMLKeyValuePair;
  Seen: string;
  i: Integer;
begin
  Table := TOMLTable;
  try
    Table.Add('zeta', TOMLInteger(1));
    Table.Add('alpha', TOMLInteger(2));
    Table.Add('mid', TOMLInteger(3));
    AssertEquals('Count', 3, Table.Count);
    Seen := '';
    for Pair in Table do
      Seen := Seen + Pair.Key + ',';
    AssertEquals('for..in order', 'zeta,alpha,mid,', Seen);
    Seen := '';
    for i := 0 to Table.Count - 1 do
      Seen := Seen + Table.Keys[i] + '=' + IntToStr(Table.Values[i].AsInteger) + ',';
    AssertEquals('Keys/Values order', 'zeta=1,alpha=2,mid=3,', Seen);
  finally
    Table.Free;
  end;
end;

procedure TTOMLTestCase.Test98_SerializerKeepsDocumentOrder;
var
  Source: string;
begin
  Source := Join([
    'title = "demo"',
    'version = 2',
    '',
    '[server]',
    'port = 8080',
    'host = "localhost"',
    '',
    '[[server.routes]]',
    'path = "/"',
    '',
    '[[server.routes]]',
    'path = "/api"',
    '',
    '[client]',
    'retries = 3']);
  AssertEquals('Round trip is byte-identical', Source, RoundTrip(Source));
end;

procedure TTOMLTestCase.Test99_FloatsRoundTripExactly;
const
  Values: array[0..8] of Double = (
    1.0, 0.1, 3.141592653589793, 1e300, 5e-324, -2.5,
    9007199254740991.0, 1.5e-7, 100.0);
  Expected: array[0..8] of string = (
    '1.0', '0.1', '3.141592653589793', '1e300', '5e-324', '-2.5',
    '9007199254740991.0', '1.5e-7', '100.0');
var
  i: Integer;
  Doc: TTOMLTable;
  Value: TTOMLValue;
  Text: string;
begin
  for i := Low(Values) to High(Values) do
  begin
    Text := SerializeSingle('f', TOMLFloat(Values[i]));
    AssertEquals('Text of ' + Expected[i], 'f = ' + Expected[i] + LineEnding, Text);
    Doc := ParseTOML(Text);
    try
      AssertTrue('Reads back ' + Expected[i], Doc.TryGetValue('f', Value));
      AssertTrue('Still a float: ' + Expected[i], Value.ValueType = tvtFloat);
      AssertTrue('Exact value: ' + Expected[i], Value.AsFloat = Values[i]);
    finally
      Doc.Free;
    end;
  end;

  AssertEquals('inf', 'f = inf' + LineEnding, SerializeSingle('f', TOMLFloat(Infinity)));
  AssertEquals('-inf', 'f = -inf' + LineEnding, SerializeSingle('f', TOMLFloat(NegInfinity)));
  AssertEquals('nan', 'f = nan' + LineEnding, SerializeSingle('f', TOMLFloat(NaN)));
  AssertEquals('-0.0', 'f = -0.0' + LineEnding, SerializeSingle('f', TOMLFloat(-0.0)));
end;

procedure TTOMLTestCase.Test100_FloatOutputIgnoresLocale;
var
  Saved: Char;
begin
  Saved := DefaultFormatSettings.DecimalSeparator;
  DefaultFormatSettings.DecimalSeparator := ',';
  try
    AssertEquals('Decimal point is always "."', 'f = 3.14' + LineEnding,
      SerializeSingle('f', TOMLFloat(3.14)));
  finally
    DefaultFormatSettings.DecimalSeparator := Saved;
  end;
end;

procedure TTOMLTestCase.Test101_TablesInsideArraysAreInline;
begin
  AssertEquals('Inline table after a scalar',
    'a = [1, { x = 1 }]' + LineEnding, RoundTrip('a = [1, {x = 1}]'));
  AssertEquals('Array of arrays of tables',
    'a = [[{ x = 1 }], []]' + LineEnding, RoundTrip('a = [[{x=1}], []]'));
  AssertEquals('An array holding one empty table is an array of tables',
    '[[a]]' + LineEnding, RoundTrip('a = [{}]'));
end;

procedure TTOMLTestCase.Test102_MixedArraysAreNeverDropped;
var
  Doc: TTOMLTable;
begin
  AssertEquals('Table first, scalar second',
    'a = [{ x = 1 }, 2]' + LineEnding, RoundTrip('a = [{x = 1}, 2]'));
  Doc := ParseTOML(RoundTrip('a = [{x = 1}, 2]'));
  try
    AssertEquals('Both items survive', 2, Doc.GetArray(['a']).Count);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test103_ImplicitParentHeaderOmitted;
var
  Root, Server, Http: TTOMLTable;
begin
  Root := TOMLTable;
  try
    Server := TOMLTable;
    Http := TOMLTable;
    Http.Add('port', TOMLInteger(80));
    Server.Add('http', Http);
    Root.Add('server', Server);
    AssertEquals('Only the leaf header is written',
      '[server.http]' + LineEnding + 'port = 80' + LineEnding, SerializeTOML(Root));

    Server.Add('empty', TOMLTable);
    AssertEquals('An empty table keeps its header',
      '[server.http]' + LineEnding + 'port = 80' + LineEnding + LineEnding +
      '[server.empty]' + LineEnding, SerializeTOML(Root));
  finally
    Root.Free;
  end;
end;

procedure TTOMLTestCase.Test104_LongArraysWrap;
var
  Numbers: TTOMLArray;
  i: Integer;
  Text: string;
  Doc: TTOMLTable;
begin
  AssertEquals('Short arrays stay on one line',
    'a = [1, 2, 3]' + LineEnding, RoundTrip('a = [1, 2, 3]'));

  Numbers := TOMLArray;
  for i := 1000 to 1029 do
    Numbers.Add(TOMLInteger(i));
  Text := SerializeSingle('numbers', Numbers);
  AssertEquals('Long array opens on its own line', 1,
    Pos('numbers = [' + LineEnding + '  1000,' + LineEnding, Text));
  AssertTrue('Long array closes on its own line',
    Pos('  1029,' + LineEnding + ']' + LineEnding, Text) > 0);
  Doc := ParseTOML(Text);
  try
    AssertEquals('Every item survives', 30, Doc.GetArray(['numbers']).Count);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test105_PathLookups;
var
  Doc: TTOMLTable;
  Raised: Boolean;
begin
  Doc := ParseTOML(Join(['[server]', 'port = 8080', 'name = "web"', 'debug = true',
    'ratio = 2']));
  try
    AssertEquals('Integer by path', 8080, Doc.GetInteger(['server', 'port'], 1));
    AssertEquals('String by path', 'web', Doc.GetString(['server', 'name']));
    AssertTrue('Boolean by path', Doc.GetBoolean(['server', 'debug']));
    AssertEquals('Integer widens to float', 2.0, Doc.GetFloat(['server', 'ratio']), 0);
    AssertEquals('Default for a missing key', 7, Doc.GetInteger(['server', 'missing'], 7));
    AssertEquals('Default for a missing parent', 'd', Doc.GetString(['nope', 'deeper'], 'd'));
    AssertNull('Cannot walk through a scalar', Doc.FindPath(['server', 'port', 'x']));
    AssertNotNull('Table by path', Doc.GetTable(['server']));
    AssertNull('Not an array', Doc.GetArray(['server']));
    AssertTrue('Contains', Doc.Contains('server'));
    AssertNull('Find missing', Doc.Find('zzz'));

    Raised := False;
    try
      Doc.GetInteger(['server', 'name']);
    except
      on E: ETOMLException do
        Raised := True;
    end;
    AssertTrue('Wrong type raises instead of returning the default', Raised);
  finally
    Doc.Free;
  end;
end;

procedure TTOMLTestCase.Test106_RemoveFreesValue;
var
  Table: TTOMLTable;
begin
  Table := ParseTOML(Join(['a = 1', 'b = [1, 2]', 'c = 3']));
  try
    AssertTrue('Remove existing key', Table.Remove('b'));
    AssertFalse('Remove missing key', Table.Remove('b'));
    AssertEquals('Count after remove', 2, Table.Count);
    AssertEquals('Order after remove', Join(['a = 1', 'c = 3']), SerializeTOML(Table));
    Table.Add('b', TOMLInteger(2));
    AssertEquals('Re-added key goes last', Join(['a = 1', 'c = 3', 'b = 2']),
      SerializeTOML(Table));
  finally
    Table.Free;
  end;
end;

procedure TTOMLTestCase.Test107_StringControlEscapes;
begin
  AssertEquals('Short escapes and \u for the rest',
    's = "\u0000a\fb\u001Bc\td"' + LineEnding,
    SerializeSingle('s', TOMLString(#0'a'#12'b'#27'c'#9'd')));
  AssertEquals('UTF-8 passes through', 's = "caf' + #$C3#$A9 + '"' + LineEnding,
    SerializeSingle('s', TOMLString('caf' + #$C3#$A9)));
end;

procedure TTOMLTestCase.Test108_TDateTimeSerializesAsLocal;
var
  Value: TTOMLDateTime;
  Saved: Char;
begin
  Value := TOMLDateTime(EncodeDate(2026, 11, 17) + EncodeTime(9, 30, 0, 0));
  AssertTrue('TDateTime has no zone, so it is local', Value.Kind = tdtLocalDateTime);
  AssertEquals('No offset, no zero milliseconds', 'd = 2026-11-17T09:30:00' + LineEnding,
    SerializeSingle('d', Value));
  AssertEquals('Milliseconds when present', 'd = 2026-11-17T09:30:00.250' + LineEnding,
    SerializeSingle('d', TOMLDateTime(EncodeDate(2026, 11, 17) + EncodeTime(9, 30, 0, 250))));

  Saved := DefaultFormatSettings.TimeSeparator;
  DefaultFormatSettings.TimeSeparator := '.';
  try
    AssertEquals('Time separator is always ":"', 'd = 2026-11-17T09:30:00' + LineEnding,
      SerializeSingle('d', TOMLDateTime(EncodeDate(2026, 11, 17) + EncodeTime(9, 30, 0, 0))));
  finally
    DefaultFormatSettings.TimeSeparator := Saved;
  end;
end;

procedure TTOMLTestCase.Test109_DuplicateKeyReportsLine;
var
  Message: string;
begin
  Message := '';
  try
    ParseTOML(Join(['a = 1', 'b = 2', 'a = 3'])).Free;
  except
    on E: ETOMLParserException do
      Message := E.Message;
  end;
  AssertTrue('Duplicate rejected with its line: ' + Message,
    Pos('Duplicate key "a" at line 3', Message) > 0);
end;

procedure TTOMLTestCase.Test110_SerializeToFileWritesExactText;
var
  Doc: TTOMLTable;
  FileName: string;
  Stream: TStringStream;
begin
  FileName := GetTempFileName;
  Doc := ParseTOML(Join(['name = "caf' + #$C3#$A9 + '"', '', '[t]', 'x = 1']));
  try
    AssertTrue('File written', SerializeTOMLToFile(Doc, FileName));
    Stream := TStringStream.Create('');
    try
      Stream.LoadFromFile(FileName);
      AssertEquals('File holds exactly the serialized text', SerializeTOML(Doc),
        Stream.DataString);
    finally
      Stream.Free;
    end;
    AssertFalse('Unwritable path returns False',
      SerializeTOMLToFile(Doc, IncludeTrailingPathDelimiter(FileName) + 'x.toml'));
  finally
    Doc.Free;
    DeleteFile(FileName);
  end;
end;

initialization
  RegisterTest(TTOMLTestCase);
end.
