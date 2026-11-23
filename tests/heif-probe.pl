# Reads the HEIF file named by its argument (ISO base media boxes: pitm, iinf,
# iref, iprp) and prints what tests/run-tests.sh asserts: the top-level images,
# the primary one, the item that holds the XMP and the image it describes, the
# sizes of the images, the appearance mapping (apple_desktop:apr: d = 0, l = 1),
# the solar table (apple_desktop:solar, a binary property list whose si
# entries give each an image, i, and the sun it was made for: altitude a,
# azimuth z, in degrees) and the time table (apple_desktop:h24, whose ti
# entries give each an image, i, and the time it shows from, t, a fraction of
# the day), and the calendar schedule (hnxdw:version and hnxdw:schedule, a JSON
# object whose frames give each an image, i, a variant and a moment).
# Dies on a file that is not a HEIF one. Perl only: it is in the test image.
use strict; use warnings; use MIME::Base64; use JSON::PP; use Scalar::Util qw(looks_like_number);
my $f = shift; open my $h, '<:raw', $f or die "cannot open $f\n"; local $/; my $d = <$h>; close $h;
sub kids {
    my ($s, $e) = @_; my @r;
    while ($s + 8 <= $e) {
        my ($sz, $t) = unpack('N a4', substr($d, $s, 8)); my $hd = 8;
        if ($sz == 1) { $sz = unpack('Q>', substr($d, $s + 8, 8)); $hd = 16 } elsif ($sz == 0) { $sz = $e - $s }
        die "bad box\n" if $sz < $hd || $s + $sz > $e;
        push @r, [$t, $s + $hd, $s + $sz]; $s += $sz;
    }
    return @r;
}
my %top = map { $_->[0] => $_ } kids(0, length $d);
my $meta = $top{meta} or die "no meta box\n";
my %m = map { $_->[0] => $_ } kids($meta->[1] + 4, $meta->[2]);
die "no pitm, iinf or iref\n" unless $m{pitm} && $m{iinf} && $m{iref};
my $pa = $m{pitm}[1];
my $pitm = ord(substr($d, $pa, 1)) == 0 ? unpack("n", substr($d, $pa + 4, 2)) : unpack("N", substr($d, $pa + 4, 4));
my ($ia, $iz) = @{$m{iinf}}[1, 2]; my $iv = ord(substr($d, $ia, 1));
my (%type, %ctype);
for my $b (kids($ia + ($iv == 0 ? 6 : 8), $iz)) {
    next unless $b->[0] eq 'infe'; my $x = $b->[1]; my $v = ord(substr($d, $x, 1)); next if $v < 2;
    my ($id, $o) = $v == 2 ? (unpack('n', substr($d, $x + 4, 2)), $x + 8) : (unpack('N', substr($d, $x + 4, 4)), $x + 10);
    my $t = substr($d, $o, 4); $type{$id} = $t;
    if ($t eq 'mime') { my @s = split /\0/, substr($d, $o + 4, $b->[2] - $o - 4); $ctype{$id} = $s[1] // '' }
}
my ($ra, $rz) = @{$m{iref}}[1, 2]; my $rv = ord(substr($d, $ra, 1)); my (@refs);
for my $b (kids($ra + 4, $rz)) {
    my $x = $b->[1]; my ($from, $n, $o) = $rv == 0 ? (unpack('n n', substr($d, $x, 4)), $x + 4) : (unpack('N n', substr($d, $x, 6)), $x + 6);
    my @to = map { $rv == 0 ? unpack('n', substr($d, $o + 2 * $_, 2)) : unpack('N', substr($d, $o + 4 * $_, 4)) } 0 .. $n - 1;
    push @refs, [$b->[0], $from, @to];
}
my %derived;
for my $r (@refs) {
    my ($t, $from, @to) = @$r;
    if ($t eq 'dimg') { $derived{$_} = 1 for @to } elsif ($t eq 'thmb' || $t eq 'auxl') { $derived{$from} = 1 }
}
my @img = grep { !$derived{$_} } sort { $a <=> $b } grep { $type{$_} =~ /^(hvc1|av01|avc1|jpeg|grid|iden|unci)$/ } keys %type;
print "images=", scalar(@img), " ids=@img pitm=$pitm\n";
my ($xmp) = grep { ($ctype{$_} // '') eq 'application/rdf+xml' } sort { $a <=> $b } keys %ctype;
print "xmp_item=", $xmp // 'none', "\n";
my ($for) = map { $_->[2] } grep { $_->[0] eq 'cdsc' && defined $xmp && $_->[1] == $xmp } @refs;
print "xmp_for=", $for // 'none', "\n";
my ($packet) = $d =~ m{(<x:xmpmeta.*?</x:xmpmeta>)}s;
my ($apr) = ($packet // '') =~ m{apple_desktop:apr="([A-Za-z0-9+/=]+)"};
my $plist = defined $apr ? decode_base64($apr) : '';
print "xmp_len=", length($packet // ''), "\n";
my @ispe;
if ($m{iprp}) {
    my %p = map { $_->[0] => $_ } kids($m{iprp}[1], $m{iprp}[2]);
    if ($p{ipco}) {
        for my $b (kids($p{ipco}[1], $p{ipco}[2])) { push @ispe, join('x', unpack('N N', substr($d, $b->[1] + 4, 8))) if $b->[0] eq 'ispe' }
    }
}
my %seen; my @uniq = grep { !$seen{$_}++ } @ispe;
print "ispe=", (@uniq ? join(' ', @uniq) : 'none'), "\n";
print "apr=", ($plist =~ /\Abplist00\xD2\x01\x02\x03\x04QdQl\x10\x00\x10\x01/ ? 'd0l1' : 'none'), "\n";

# bplist(<bytes>): the top object of a binary property list (bplist00) as Perl
# data: hashes, arrays, numbers, strings. Dies on anything else.
sub bplist {
    my ($p) = @_;
    length($p) >= 40 && substr($p, 0, 8) eq 'bplist00' or die "not a bplist00\n";
    my ($osz, $rsz, $n, $top, $tab) = unpack('x6 C C Q> Q> Q>', substr($p, -32));
    $osz >= 1 && $osz <= 8 && $rsz >= 1 && $rsz <= 8 && $top < $n && $tab + $n * $osz <= length($p) - 32
        or die "bad bplist trailer\n";
    my $uint = sub { my ($at, $w) = @_; my $v = 0; $v = $v * 256 + ord(substr($p, $at + $_, 1)) for 0 .. $w - 1; $v };
    my @off = map { $uint->($tab + $_ * $osz, $osz) } 0 .. $n - 1;
    my $depth = 0;
    my $obj; $obj = sub {
        my ($r) = @_;
        $r < $n && $off[$r] < $tab or die "bad bplist reference\n";
        ++$depth <= 8 or die "bplist too deep\n";
        my $o = $off[$r]; my $m = ord(substr($p, $o, 1)); my ($hi, $lo) = ($m >> 4, $m & 15);
        my ($c, $s) = ($lo, $o + 1);
        if ($lo == 15 && ($hi == 5 || $hi == 10 || $hi == 13)) {
            my $im = ord(substr($p, $o + 1, 1)); $im >> 4 == 1 && ($im & 15) <= 3 or die "bad bplist count\n";
            my $w = 1 << ($im & 15); ($c, $s) = ($uint->($o + 2, $w), $o + 2 + $w);
        }
        my $v;
        if ($m == 0x08 || $m == 0x09) { $v = $m - 0x08 }
        elsif ($hi == 1 && $lo <= 3) { my $w = 1 << $lo; $v = $w == 8 ? unpack('q>', substr($p, $o + 1, 8)) : $uint->($o + 1, $w) }
        elsif ($m == 0x22) { $v = unpack('f>', substr($p, $o + 1, 4)) }
        elsif ($m == 0x23) { $v = unpack('d>', substr($p, $o + 1, 8)) }
        elsif ($hi == 5) { $v = substr($p, $s, $c) }
        elsif ($hi == 10) { $v = [map { $obj->($uint->($s + $_ * $rsz, $rsz)) } 0 .. $c - 1] }
        elsif ($hi == 13) {
            my %h;
            for (0 .. $c - 1) {
                my $k = $obj->($uint->($s + $_ * $rsz, $rsz));
                !ref $k or die "bad bplist key\n";
                $h{$k} = $obj->($uint->($s + ($c + $_) * $rsz, $rsz));
            }
            $v = \%h;
        }
        else { die sprintf("bplist object 0x%02x not read\n", $m) }
        $depth--;
        return $v;
    };
    return $obj->($top);
}

# The solar table: none (no apple_desktop:solar), bad (not a property list
# with a non-empty si array), else its number of entries; then whether every
# entry names one of the images (an integer i, 0 <= i < images) with a finite
# altitude in [-90, 90] and azimuth in [0, 360], and how many images the
# entries name.
my ($solar) = ($packet // '') =~ m{apple_desktop:solar="([A-Za-z0-9+/=]+)"};
if (!defined $solar) {
    print "solar=none\n";
} else {
    my $t = eval { bplist(decode_base64($solar)) };
    my $si = ref $t eq 'HASH' ? $t->{si} : undef;
    if (ref $si ne 'ARRAY' || !@$si) {
        print "solar=bad\n";
    } else {
        my $num = sub { my ($v) = @_; defined $v && !ref $v && looks_like_number($v) && $v == $v && abs($v) != 9**9**9 };
        my ($ok, %used) = (1);
        for my $e (@$si) {
            my $good = ref $e eq 'HASH' && $num->($e->{i}) && $e->{i} == int($e->{i}) && $e->{i} >= 0 && $e->{i} < @img
                && $num->($e->{a}) && $e->{a} >= -90 && $e->{a} <= 90 && $num->($e->{z}) && $e->{z} >= 0 && $e->{z} <= 360;
            if ($good) { $used{$e->{i}} = 1 } else { $ok = 0 }
        }
        print "solar=", scalar(@$si), "\n", "solar_range=", ($ok ? 'ok' : 'bad'), "\n", "solar_images=", scalar(keys %used), "\n";
    }
}

# The time table, as the solar one: none, bad, else its number of entries;
# then whether every entry names one of the images with a time t in [0, 1],
# no two at the same time, and how many images the entries name.
my ($h24) = ($packet // '') =~ m{apple_desktop:h24="([A-Za-z0-9+/=]+)"};
if (!defined $h24) {
    print "h24=none\n";
} else {
    my $t = eval { bplist(decode_base64($h24)) };
    my $ti = ref $t eq 'HASH' ? $t->{ti} : undef;
    if (ref $ti ne 'ARRAY' || !@$ti) {
        print "h24=bad\n";
    } else {
        my $num = sub { my ($v) = @_; defined $v && !ref $v && looks_like_number($v) && $v == $v && abs($v) != 9**9**9 };
        my ($ok, %used, %at) = (1);
        for my $e (@$ti) {
            my $good = ref $e eq 'HASH' && $num->($e->{i}) && $e->{i} == int($e->{i}) && $e->{i} >= 0 && $e->{i} < @img
                && $num->($e->{t}) && $e->{t} >= 0 && $e->{t} <= 1 && !$at{$e->{t}}++;
            if ($good) { $used{$e->{i}} = 1 } else { $ok = 0 }
        }
        print "h24=", scalar(@$ti), "\n", "h24_range=", ($ok ? 'ok' : 'bad'), "\n", "h24_images=", scalar(keys %used), "\n";
    }
}

# The calendar schedule: none (no hnxdw:schedule), bad (not a JSON object with
# a list of frames), else its version and number of frames; then whether every
# frame names one of the images with a variant and a moment of the day (dawn,
# day, dusk, night), no (variant, moment) twice, and how many images the frames
# name.
my ($hv) = ($packet // '') =~ m{hnxdw:version="([0-9]+)"};
my ($hs) = ($packet // '') =~ m{<hnxdw:schedule>([^<]*)</hnxdw:schedule>};
if (!defined $hs) {
    print "hnxdw=none\n";
} else {
    my %ent = (quot => '"', amp => '&', lt => '<', gt => '>', apos => "'");
    $hs =~ s/&(quot|amp|lt|gt|apos);/$ent{$1}/g;
    my $j = eval { JSON::PP->new->utf8->decode($hs) };
    my $fr = ref $j eq 'HASH' ? $j->{frames} : undef;
    if (ref $fr ne 'ARRAY' || !@$fr) {
        print "hnxdw=bad\n";
    } else {
        my %moment = map { $_ => 1 } qw(dawn day dusk night);
        my ($ok, %used, %pair) = (1);
        for my $e (@$fr) {
            my $good = ref $e eq 'HASH' && looks_like_number($e->{i} // '') && $e->{i} == int($e->{i})
                && $e->{i} >= 0 && $e->{i} < @img
                && defined $e->{variant} && !ref $e->{variant} && $e->{variant} =~ /\A[a-z][a-z0-9-]*\z/
                && defined $e->{moment} && !ref $e->{moment} && $moment{$e->{moment}}
                && !$pair{"$e->{variant} $e->{moment}"}++;
            if ($good) { $used{$e->{i}} = 1 } else { $ok = 0 }
        }
        print "hnxdw=", scalar(@$fr), "\n", "hnxdw_version=", $hv // 'none', "\n",
            "hnxdw_range=", ($ok ? 'ok' : 'bad'), "\n", "hnxdw_images=", scalar(keys %used), "\n";
    }
}
