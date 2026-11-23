# Writes a small HEIF file for tests/run-tests.sh, with only the boxes
# tests/heif-probe.pl reads: no picture data, so no viewer shows it.
#   perl make-heif.pl <out> <images> <WxH> <table> [<xmp item for>]
# <images> top-level hvc1 images (ids 1 to N, 1 the primary) of size WxH; an
# XMP item (id N + 1) describing image 1, or the one named last; in it an
# apple_desktop:solar table made from <table>: a JSON array of entries such as
# {"i": 0, "a": 12.5, "z": 180}, written as a binary property list (bplist00)
# like Apple's, a key left out when the entry has none; "raw:<base64>" puts
# <base64> there as it is, and "none" leaves the table out. "h24:<JSON array>"
# writes an apple_desktop:h24 table instead, of entries such as
# {"i": 0, "t": 0.25}. "cal:<JSON array>" writes a calendar schedule instead
# (hnxdw:version="1" and hnxdw:schedule, a JSON object of these frames, such as
# {"i": 0, "variant": "summer", "moment": "day"}). Perl only: it is in the test
# image.
use strict; use warnings; use JSON::PP; use MIME::Base64;

my ($out, $n, $size, $table, $for) = @ARGV;
defined $table && $n =~ /\A[1-9][0-9]?\z/ && $size =~ /\A([1-9][0-9]*)x([1-9][0-9]*)\z/
    or die "usage: make-heif.pl <out> <images> <WxH> <table> [<xmp item for>]\n";
my ($w, $h) = ($1, $2);
$for //= 1;

sub box { my ($t, $body) = @_; pack('N a4', 8 + length $body, $t) . $body }
sub full { my ($t, $v, $body) = @_; box($t, pack('C a3', $v, "\0\0\0") . $body) }

# A bplist00 of {<top>: [entries]}, each entry a dictionary of <keys>:
# one-byte object references (fewer than 256 objects), two-byte offsets.
sub bplist_table {
    my ($top_key, $keys, $entries) = @_;
    my @obj;
    my $add = sub { push @obj, $_[0]; $#obj };
    my $count = sub { my ($hi, $c) = @_; $c < 15 ? pack('C', $hi << 4 | $c) : pack('C C C', $hi << 4 | 15, 0x10, $c) };
    my $str = sub { $count->(5, length $_[0]) . $_[0] };
    my $num = sub {
        my ($v) = @_;
        return $v =~ /\A[0-9]+\z/ && $v < 256 ? pack('C C', 0x10, $v) : pack('C d>', 0x23, $v);
    };
    my $top = $add->(undef);
    my %key = map { $_ => $add->($str->($_)) } $top_key, @$keys;
    my $arr = $add->(undef);
    my @refs;
    for my $e (@$entries) {
        my $d = $add->(undef);
        my @k = grep { exists $e->{$_} } @$keys;
        my @v = map { $add->($num->($e->{$_})) } @k;
        $obj[$d] = $count->(13, scalar @k) . pack('C*', (map { $key{$_} } @k), @v);
        push @refs, $d;
    }
    $obj[$arr] = $count->(10, scalar @refs) . pack('C*', @refs);
    $obj[$top] = $count->(13, 1) . pack('C C', $key{$top_key}, $arr);
    @obj < 256 or die "too many entries\n";
    my $body = 'bplist00'; my @off;
    for (@obj) { push @off, length $body; $body .= $_ }
    my $tab = length $body;
    $body .= pack('n*', @off);
    return $body . pack('x6 C C Q> Q> Q>', 2, 1, scalar @obj, $top, $tab);
}

my ($attr, $inner) = ('', '');
if ($table ne 'none') {
    if ($table =~ /\Acal:(.*)\z/s) {
        my $c = JSON::PP->new->canonical;
        my $json = $c->encode({ version => 1, frames => $c->decode($1) });
        my %ent = ('"' => '&quot;', '&' => '&amp;', '<' => '&lt;', '>' => '&gt;');
        $json =~ s/(["&<>])/$ent{$1}/g;
        $attr = qq{ xmlns:hnxdw="https://hyprnux.org/ns/dynamic-wallpaper/1.0/" hnxdw:version="1"};
        $inner = "<hnxdw:schedule>$json</hnxdw:schedule>";
    } elsif ($table =~ /\Ah24:(.*)\z/s) {
        my $b64 = encode_base64(bplist_table('ti', [qw(i t)], JSON::PP->new->decode($1)), '');
        $attr = qq{ apple_desktop:h24="$b64"};
    } else {
        my $b64 = $table =~ /\Araw:(.*)\z/s ? $1 : encode_base64(bplist_table('si', [qw(a i z)], JSON::PP->new->decode($table)), '');
        $attr = qq{ apple_desktop:solar="$b64"};
    }
}
my $xmp = '<x:xmpmeta xmlns:x="adobe:ns:meta/"><rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">'
    . qq{<rdf:Description rdf:about="" xmlns:apple_desktop="http://ns.apple.com/namespace/1.0/"$attr}
    . ($inner eq '' ? '/>' : ">$inner</rdf:Description>")
    . '</rdf:RDF></x:xmpmeta>';

my $x = $n + 1;
my $infe = join '', (map { full('infe', 2, pack('n n a4', $_, 0, 'hvc1') . "\0") } 1 .. $n),
    full('infe', 2, pack('n n a4', $x, 0, 'mime') . "\0application/rdf+xml\0");
my $meta = full('meta', 0,
    full('hdlr', 0, pack('N a4 x12', 0, 'pict') . "\0")
    . full('pitm', 0, pack('n', 1))
    . full('iinf', 0, pack('n', $x) . $infe)
    . full('iref', 0, box('cdsc', pack('n n n', $x, 1, $for)))
    . box('iprp', box('ipco', full('ispe', 0, pack('N N', $w, $h)))
        . full('ipma', 0, pack('N', $n) . join('', map { pack('n C C', $_, 1, 0x81) } 1 .. $n))));
open my $fh, '>:raw', $out or die "cannot write $out\n";
print $fh box('ftyp', 'heic' . pack('N', 0) . 'mif1heic'), $meta, box('mdat', $xmp);
close $fh or die "cannot write $out\n";
