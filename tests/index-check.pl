# Checks the collection.json named by its argument, the index the shell and
# Settings read to list /usr/share/backgrounds/hyprnux/, against the pictures
# tests/run-tests.sh names in the environment: HEIFS and JPEGS (file names,
# space-separated), SIZES (name=WxH ...) and KINDS (name=kind ..., one per HEIF
# file). Prints one line per problem and exits 1 if there is one. Perl only
# (JSON::PP, in perl's core): it is in the test image.
# The format itself is described once, by schema/collection.schema.json (and
# docs/index-format.md): this script reads that file, found from its own place, for the
# keys of the collection and of an item, the keys each one must have, the kinds
# and the languages a name must have; it refuses a schema it cannot use, never
# passes with it. It checks the rest of the schema's rules by hand.
#   - A regular file of at most 262144 bytes (256 KiB) and one JSON object: a
#     reader takes a bigger or malformed file as no index at all.
#   - The keys the schema lists, and no other (the schema says
#     additionalProperties false): a reader ignores an unknown key, so a
#     misspelled one would be lost without a word. Every key the schema requires.
#   - name: a name in each language the schema requires (English), and strings
#     only.
# What this collection adds to the format:
#   - items: the HEIF files in the order of HEIFS (the default one first). Each
#     one has a name, an author, a preview, dynamic true (never static) and
#     the kind KINDS gives its HEIF file, one of the schema's kinds, which
#     tells Settings how to show it:
#       appearance (a dark and a light picture): two JPEGs of its own size as
#       thumbnails, preview the dark one, previewLight the -light one;
#       solar (pictures for the sun's position), time (pictures for the
#       time of day) and calendar (pictures for the season, the date and the
#       moment of the day): preview only, a JPEG of its shape and no bigger.
#     Each item's license is the SPDX identifier LICENSES gives its HEIF file
#     (name=id ...); a CC-BY-4.0 item's author is Hyprnux: the pictures made
#     for Hyprnux are never MIT.
#     A JPEG is the thumbnail of one item at most.
#   - hidden: each JPEG once, and nothing else.
#   - preview: the first item's preview.
use strict; use warnings; use JSON::PP; use FindBin qw($Bin);

my $f = shift // die "usage: index-check.pl <collection.json>\n";
my $max_bytes = 262144;
my @heifs = split ' ', $ENV{HEIFS} // '';
my @jpegs = split ' ', $ENV{JPEGS} // '';
my %size = map { split /=/, $_, 2 } split ' ', $ENV{SIZES} // '';
my %kind = map { split /=/, $_, 2 } split ' ', $ENV{KINDS} // '';
my %licence = map { split /=/, $_, 2 } split ' ', $ENV{LICENSES} // '';
@heifs && @jpegs && (grep { $kind{$_} } @heifs) == @heifs && (grep { $licence{$_} } @heifs) == @heifs
    or die "HEIFS, JPEGS, KINDS and LICENSES are not set\n";

# The schema, which is the one description of the format: it sits in
# ../schema/, beside tests/ wherever this package folder is copied.
my $schema_file = "$Bin/../schema/collection.schema.json";
sub no_schema { print "schema $schema_file: ", join('', @_), "\n"; exit 1 }
sub is_obj { ref $_[0] eq 'HASH' }
sub is_text { defined $_[0] && !ref $_[0] && length $_[0] }
# The sub-schema a "$ref": "#/$defs/<name>" points to; anything else is no ref.
sub deref {
    my ($s, $root) = @_;
    is_obj($s) && defined $s->{'$ref'} or return $s;
    $s->{'$ref'} =~ m{\A#/\$defs/([A-Za-z0-9_-]+)\z} && is_obj($root->{'$defs'}) && is_obj($root->{'$defs'}{$1})
        or no_schema "cannot follow $s->{'$ref'}";
    return $root->{'$defs'}{$1};
}
# (the keys of an object schema, the keys it requires, whether it refuses others)
sub keys_of {
    my ($s, $what) = @_;
    is_obj($s) && is_obj($s->{properties}) && %{$s->{properties}} or no_schema "$what has no properties";
    my $req = $s->{required};
    ref $req eq 'ARRAY' && @$req && !grep({ !is_text($_) || !exists $s->{properties}{$_} } @$req)
        or no_schema "$what has no list of required keys, or one that is not a property";
    my $ap = $s->{additionalProperties};
    return ({ map { $_ => 1 } keys %{$s->{properties}} }, [@$req],
        ref $ap eq 'JSON::PP::Boolean' && !$ap ? 1 : 0);
}
-f $schema_file or no_schema "is missing";
my $schema = do {
    open my $sh, '<:raw', $schema_file or no_schema "cannot be read";
    my $t = do { local $/; <$sh> };
    close $sh;
    my $d = eval { JSON::PP->new->utf8->decode($t) };
    is_obj($d) or no_schema "is not one JSON object", $@ ? ": " . $@ =~ s/ at \S+ line [0-9]+\.?\s*\z//r : '';
    $d;
};
my $item_schema = is_obj($schema->{properties}) && is_obj($schema->{properties}{items})
    ? deref($schema->{properties}{items}{items}, $schema) : undef;
my ($top, $top_required, $top_closed) = keys_of($schema, 'the collection');
my ($known, $item_required, $item_closed) = keys_of($item_schema, 'an item');
my $kinds = $known->{kind} ? $item_schema->{properties}{kind}{enum} : undef;
ref $kinds eq 'ARRAY' && @$kinds && !grep({ !is_text($_) } @$kinds) or no_schema "lists no kinds (items.kind.enum)";
# The languages a name must have: from the schema of the collection's name and
# of an item's.
sub name_langs {
    my ($key, $props, $what) = @_;
    my $n = deref($props->{$key}, $schema);
    my $req = is_obj($n) ? $n->{required} : undef;
    ref $req eq 'ARRAY' && grep({ $_ eq 'en' } @$req) && !grep({ !is_text($_) } @$req)
        or no_schema "does not require an English name in $what";
    return [@$req];
}
my $top_langs = name_langs('name', $schema->{properties}, 'the collection');
my $item_langs = name_langs('name', $item_schema->{properties}, 'an item');
my %language = (en => 'English');
# The rules of this collection below read these keys of an item: it needs them
# even where the format would not require one.
my %need;
my @item_need = grep { !$need{$_}++ } @$item_required, qw(name dynamic kind preview author license);

my @bad;
sub bad { push @bad, join '', @_; return }
# A non-empty JSON string: JSON::PP decodes a number as a number, which it
# encodes again without quotes.
my $one = JSON::PP->new->allow_nonref;
sub is_str { my ($v) = @_; defined $v && !ref $v && length $v && $one->encode($v) =~ /\A"/ }
sub is_jpeg { my ($v) = @_; is_str($v) && grep { $_ eq $v } @jpegs }

# A name is an object of strings with a text in each language the schema
# requires.
sub names_ok {
    my ($what, $n, $langs) = @_;
    ref $n eq 'HASH' && %$n or return bad "$what: name is not an object of strings";
    is_str($n->{$_}) or bad "$what: no ", $language{$_} // $_, " name" for @$langs;
    for (sort keys %$n) { is_str($n->{$_}) or bad "$what: name.$_ is not a non-empty string" }
}

-f $f && !-l $f or (print("$f is not a regular file\n"), exit 1);
my $len = -s $f;
$len <= $max_bytes or bad "$len bytes: a reader takes an index of more than 256 KiB ($max_bytes bytes) as no index";
open my $h, '<:raw', $f or die "cannot read $f\n";
my $text = do { local $/; <$h> };
close $h;
my $j = eval { JSON::PP->new->utf8->decode($text) };
unless (ref $j eq 'HASH') {
    print "not one JSON object: ", ($@ ? $@ =~ s/\s+\z//r : 'another value'), "\n";
    exit 1;
}

if ($top_closed) { for (sort keys %$j) { $top->{$_} or bad "unknown key $_" } }
for (@$top_required) { exists $j->{$_} or bad "no $_" }
names_ok('the collection', $j->{name}, $top_langs);

my $items = $j->{items};
if (ref $items ne 'ARRAY') {
    bad "items is not an array";
} else {
    my @files = map { ref $_ eq 'HASH' && is_str($_->{file}) ? $_->{file} : '?' } @$items;
    "@files" eq "@heifs" or bad "items name [@files], want the HEIF files [@heifs] in this order";
    my %thumb_of;
    for my $i (0 .. $#$items) {
        my $it = $items->[$i];
        ref $it eq 'HASH' or (bad("item $i is not an object"), next);
        my $w = "item $i ($files[$i])";
        if ($item_closed) { for (sort keys %$it) { $known->{$_} or bad "$w: unknown key $_" } }
        for (@item_need) { exists $it->{$_} or bad "$w: no $_" }
        names_ok($w, $it->{name}, $item_langs) if exists $it->{name};
        exists $it->{author} && !is_str($it->{author}) and bad "$w: author is not a non-empty string";
        my $l = $it->{license};
        my $lw = $licence{$files[$i]} // '?';
        if (!is_str($l)) { exists $it->{license} and bad "$w: license is not a non-empty string" }
        elsif ($l ne $lw) { bad "$w: license $l, want $lw" }
        elsif ($l eq 'CC-BY-4.0' && (!is_str($it->{author}) || $it->{author} ne 'Hyprnux')) { bad "$w: a CC-BY-4.0 picture's author is not Hyprnux" }
        exists $it->{dynamic} && !(ref $it->{dynamic} eq 'JSON::PP::Boolean' && $it->{dynamic}) and bad "$w: dynamic is not true";
        for my $k (qw(preview previewLight)) {
            my $p = $it->{$k};
            next unless is_jpeg($p);
            exists $thumb_of{$p} and bad "$w: $p is already the thumbnail of item $thumb_of{$p}";
            $thumb_of{$p} //= $i;
        }
        my $s = $size{$files[$i]} // '?';
        my $k = $it->{kind};
        if (!is_str($k)) { exists $it->{kind} and bad "$w: kind is not a non-empty string"; next }
        (grep { $_ eq $k } @$kinds)
            or (bad("$w: kind $k is not one of the schema's kinds (@$kinds)"), next);
        # The format has static pictures; this collection has none.
        $k eq 'static' and (bad("$w: kind static: every wallpaper of this collection is dynamic"), next);
        my $want = $kind{$files[$i]} // '?';
        $k eq $want or bad "$w: kind $k, the HEIF file is $want";
        if ($k ne 'appearance') {
            exists $it->{previewLight} and bad "$w: a $k item has no previewLight";
            my $p = $it->{preview};
            is_jpeg($p) or (bad("$w: preview is not one of the JPEGs"), next);
            my ($pw, $ph) = ($size{$p} // '') =~ /\A([0-9]+)x([0-9]+)\z/;
            my ($hw, $hh) = $s =~ /\A([0-9]+)x([0-9]+)\z/;
            defined $pw && defined $hw && $pw * $hh == $hw * $ph && $pw <= $hw
                or bad "$w: preview $p is ", $size{$p} // '?', ", not of the HEIF file's shape ($s) and no bigger";
            next;
        }
        for my $k (qw(preview previewLight)) {
            my $p = $it->{$k};
            is_jpeg($p) or (bad("$w: $k is not one of the JPEGs"), next);
            ($size{$p} // '') eq $s or bad "$w: $k $p is $size{$p}, the HEIF file is $s";
        }
        is_jpeg($it->{preview}) && is_jpeg($it->{previewLight}) or next;
        $it->{preview} !~ /-light\.jpg\z/ && $it->{previewLight} =~ /-light\.jpg\z/
            or bad "$w: preview is not the dark JPEG or previewLight not the -light one";
    }
}

my $hidden = $j->{hidden};
if (ref $hidden ne 'ARRAY') {
    bad "hidden is not an array";
} else {
    my @h = map { is_str($_) ? $_ : '?' } @$hidden;
    join(' ', sort @h) eq join(' ', sort @jpegs) or bad "hidden is [@h], want each JPEG once [@jpegs]";
}

my $first = ref $items eq 'ARRAY' && ref $items->[0] eq 'HASH' ? $items->[0]{preview} : undef;
is_str($j->{preview}) && is_str($first) && $j->{preview} eq $first or bad "preview is not the first item's preview";

print "$_\n" for @bad;
exit(@bad ? 1 : 0);
