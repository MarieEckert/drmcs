{$mode objfpc}
program drmcs;

{$H+} {$codepage utf8}
{$scopedenums on} {$writeableconst off} {$modeswitch arrayoperators}

{
	drmcs -- Print DRM connector information.

	Copyright (c) 2026, Marie Eckert
	Licensed under the ISC license.

	This is a very simple utility for getting DRM connector and card
	information in one thing with some simple optional filtering (card and
	specific connector).

	drmcs stands for "DRM connector status" and is carried over from a bash
	script which largely did the same thing.
}

uses
	GetOpts,
	regexpr,
	StrUtils,
	SysUtils,
	Types;

type
	TExecParams = record
		connector	: String;
		card		: String;
		noFormat	: Boolean;
	end;

const
	VERSION = '1.0';
	DRM_DIR = '/sys/class/drm/';
	SEARCH_PATTERN = DRM_DIR + '*';

{$include licenses.inc}

procedure ShowHelp;
const
	{ The indentation here is fine, just to help with not exceeding 80 columns
	  in the code or the final help text output.
	}
	TEXT: array of String = (
'drmcs version ' + VERSION,
'Copyright (c) 2026,  Marie Eckert',
'Licensed under the ISC License.',
'',
'USAGE: drmcs [-h | --help | OPTIONS...]',
'',
'    Print DRM connector information.',
'',
'OPTIONS',
'    -h, --help',
'        Show this help text.',
'    --licenses',
'        Display the license of this software and the components it uses',
'    -c NAME, --connector=NAME',
'        Specify a connector to print information about.',
'    --card=NAME',
'        Only show information for the specified card and its connectors.',
'    -n, --no-format',
'        Disable special formatting of program output.'
);
var
	s: String;
begin
	for s in TEXT do
		WriteLn(StdErr, s);
	Halt;
end;

procedure ShowLicenses;
begin
	WriteLn(StdErr, '-- DRMCS');
	WriteLn(StdErr);
	WriteLn(StdErr, DRMCS_LICENSE);
	WriteLn(StdErr);
	WriteLn(StdErr, '-- TRegExpr');
	WriteLn(StdErr);
	WriteLn(StdErr, TREGEXPR_LICENSE);
	WriteLn(StdErr);
	WriteLn(StdErr, '-- freepascal RTL');
	WriteLn(StdErr);
	WriteLn(StdErr, FPC_RTL_NOTICE);
	Halt;
end;

procedure ParseOpts(var execParams: TExecParams);
var
	ch		: Char;
	optIx	: LongInt;
	opts	: array [1..5] of TOption;
begin
	execParams := Default(TExecParams);

	with opts[1] do
	begin
		name	:= 'help';
		has_arg	:= 0;
		flag	:= Nil;
		value	:= #0;
	end;
	with opts[2] do
	begin
		name	:= 'connector';
		has_arg	:= 1;
		flag	:= Nil;
		value	:= 'c';
	end;
	with opts[3] do
	begin
		name	:= 'no-format';
		has_arg	:= 0;
		flag	:= Nil;
		value	:= #0;
	end;
	with opts[4] do
	begin
		name	:= 'card';
		has_arg	:= 1;
		flag	:= Nil;
		value	:= #0;
	end;
	with opts[5] do
	begin
		name	:= 'licenses';
		has_arg	:= 0;
		flag	:= Nil;
		value	:= #0;
	end;

	repeat
		ch := GetLongOpts('hc:n', @opts[1], optIx);
		case ch of
		#0: begin
			if optIx = 1 then
				ShowHelp
			else if optIx = 2 then
				execParams.connector := OptArg
			else if optIx = 3 then
				execParams.noFormat := True
			else if optIx = 4 then
				execParams.card := OptArg
			else if optIx = 5 then
				ShowLicenses;
		end;
		'h': ShowHelp;
		'c': execParams.connector	:= OptArg;
		'n': execParams.noFormat	:= True;
		'?', ':': Halt(1);
		end;
	until ch = EndOfOptions;
end;

procedure Heading(
	const str: String;
	const indent: Integer;
	const noFormat: Boolean
);
begin
	Write(StringOfChar(' ', 4 * indent));
	if not noFormat then
		Write(#27'[1;4m');
	Write(str);
	if not noFormat then
		Write(#27'[0m');
	WriteLn;
end;

function FileIntro(
	const name: String;
	const indent: Integer;
	const noFormat: Boolean
): String;
var
	pipe			: String;
	indentStr		: String;
	contentIndent	: String;
begin
	indentStr := StringOfChar(' ', 4 * indent);
	pipe := '| ';
	if not noFormat then
		pipe := #27'[1m' + pipe + #27'[0m';
	contentIndent := indentStr + pipe + StringOfChar(' ', Length(name)) + pipe;
	result := contentIndent;
	Write(indentStr);
	if not noFormat then
		Write(#27'[1m');
	Write('| ', name, ': ');
	if not noFormat then
		Write(#27'[0m');
end;

procedure ShowBinaryFile(
	const name: String;
	const path: String;
	const indent: Integer;
	const noFormat: Boolean
);
var
	f				: File of Byte;
	chunk			: array [0..15] of Byte;
	numRead, ix, rix: UInt32;
	contentIndent	: String;
begin
	FileMode := 0;
	AssignFile(f, path);
	ReSet(f);

	contentIndent := FileIntro(name, indent, noFormat);

	ix := 0;
	while True do
	begin
		BlockRead(f, chunk, Length(chunk), numRead);
		if numRead = 0 then
		begin
			if ix = 0 then
				WriteLn('[NO DATA]');
			break;
		end;
		if ix > 0 then
			Write(contentIndent);
		Write(Format('%.04x  ', [ix * Length(chunk)]));
		for rix := 0 to numRead - 1 do
		begin
			if rix mod 2 = 0 then
				Write(' ');
			Write(Format('%.02x', [chunk[rix]]));
		end;
		WriteLn;
		Inc(ix);
	end;

	Close(f);
end;

procedure ShowFile(
	const name: String;
	const path: String;
	const indent: Integer;
	const noFormat: Boolean
);
var
	f					: TextFile;
	s, contentIndent	: String;
begin
	contentIndent := FileIntro(name, indent, noFormat);

	try
		AssignFile(f, path);
		ReSet(f);

		if not Eof(f) then
			ReadLn(f, s)
		else
		begin
			WriteLn('[NO DATA]');
			exit;
		end;

		WriteLn(s);

		while not Eof(f) do
		begin
			ReadLn(f, s);
			WriteLn(contentIndent, s);
		end;

		Close(f);
	except
		on E: EInOutError do
		begin
			WriteLn('[IO ERROR]');
		end;
	end;
end;

procedure ShowGenericDirectory(
	const title: String;
	const dir: String;
	const indent: Integer;
	const noFormat: Boolean
);
var
	searchRec	: TSearchRec;
begin
	Heading(title, indent, noFormat);
	if FindFirst(dir + '/*', faAnyFile, searchRec) <> 0 then
	begin
		WriteLn(StdErr, 'Error whilst trying to iterate dir "', dir, '"');
		Halt(2);
	end;

	repeat
		with searchRec do
		begin
			if (attr and faDirectory) = faDirectory then
				continue;

			ShowFile(name, dir + '/' + name, indent + 1, noFormat);
		end;
	until FindNext(searchRec) <> 0;
	FindClose(searchRec);
end;

procedure ShowCard(const card: String; const noFormat: Boolean);
var
	searchRec	: TSearchRec;
	powerDir	: Boolean;
begin
	Heading('card ' + card, 0, noFormat);
	if FindFirst(DRM_DIR + card + '/*', faAnyFile, searchRec) <> 0 then
	begin
		WriteLn(StdErr, 'Error whilst trying to iterate card "', card, '"');
		Halt(2);
	end;

	powerDir := False;
	repeat
		with searchRec do
		begin
			if (attr and faDirectory) = faDirectory then
			begin
				if name = 'power' then
					powerDir := True;
				continue;
			end;

			ShowFile(name, DRM_DIR + card + '/' + name, 1, noFormat);
		end;
	until FindNext(searchRec) <> 0;
	FindClose(searchRec);

	if powerDir then
		ShowGenericDirectory('power', DRM_DIR + card + '/power', 1, noFormat);
end;

procedure ShowConnector(const connector: String; const noFormat: Boolean);
var
	searchRec	: TSearchRec;
	powerDir	: Boolean;
begin
	Heading('connector ' + connector, 0, noFormat);
	if FindFirst(DRM_DIR + connector + '/*', faAnyFile, searchRec) <> 0 then
	begin
		WriteLn(
			StdErr,
			'Error whilst trying to iterate connector "', connector, '"'
		);
		Halt(2);
	end;

	powerDir := False;
	repeat
		with searchRec do
		begin
			if (attr and faDirectory) = faDirectory then
			begin
				if name = 'power' then
					powerDir := True;
				continue;
			end;

			if name = 'edid' then
				ShowBinaryFile(
					'edid',
					DRM_DIR + connector + '/edid',
					1,
					noFormat
				)
			else
				ShowFile(name, DRM_DIR + connector + '/' + name, 1, noFormat);
		end;
	until FindNext(searchRec) <> 0;
	FindClose(searchRec);

	if powerDir then
		ShowGenericDirectory(
			'power',
			DRM_DIR + connector + '/power',
			1,
			noFormat
		);
end;

function IsPartOfCard(const card, name: String): Boolean;
begin
	exit((Length(card) = 0) or StartsStr(card, name));
end;

function IsCard(const cardA, cardB: String): Boolean;
begin
	exit((Length(cardA) = 0) or (cardA = cardB));
end;

var
	execParams	: TExecParams;
	searchRec	: TSearchRec;

	connectors	: TStringDynArray;
	cards		: TStringDynArray;
	files		: TStringDynArray;

	str : String;
begin
	ParseOpts(execParams);

	if FindFirst(SEARCH_PATTERN, faAnyFile, searchRec) <> 0 then
	begin
		WriteLn(StdErr, 'Error whilst trying to iterate "', SEARCH_PATTERN,'"');
		Halt(2);
	end;

	SetLength(connectors, 0);
	SetLength(cards, 0);
	SetLength(files, 0);

	repeat
		with searchRec do
		begin
			if (attr and faDirectory) = faDirectory then
			begin
				if StartsStr('card', name) then
					if ExecRegExpr('card[0-9]+-.*', UnicodeString(name)) then
						connectors += [name]
					else if ExecRegExpr('card[0-9]', UnicodeString(name)) then
						cards += [name]
			end	else
				files += [name];
		end;
	until FindNext(searchRec) <> 0;
	FindClose(searchRec);

	if Length(execParams.connector) > 0 then
	begin
		if not IsPartOfCard(execParams.card, execParams.connector) then
		begin
			WriteLn(
				StdErr,
				'Warning: The specified connector is not part of the specified '
				+ 'card ("', execParams.card,'")'
			);
			WriteLn(StdErr, 'Warning: Aborting');
			Halt(4);
		end;

		for str in connectors do
		begin
			if str <> execParams.connector then
				continue;

			ShowConnector(str, execParams.noFormat);
			Halt;
		end;
		WriteLn(StdErr, 'No such connector: "', execParams.connector,'"');
		Halt(3);
	end;

	for str in files do
		ShowFile(str, DRM_DIR + '/' + str, 0, execParams.noFormat);

	for str in cards do
		if IsCard(execParams.card, str) then
			ShowCard(str, execParams.noFormat);

	for str in connectors do
		if IsPartOfCard(execParams.card, str) then
			ShowConnector(str, execParams.noFormat);
end.
