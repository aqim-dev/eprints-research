use strict;
use warnings;
use utf8;
use EPrints;
use Encode qw(encode decode FB_CROAK);

my $repo = $ENV{BENCHMARK_REPO}
    or die "Repository required\n";

die "Invalid benchmark repository\n"
    unless $repo eq "epbench" || $repo eq "epbench84";

my $session = EPrints::Session->new(1, $repo, 0);
my $db = $session->get_database;
my $dbh = $db->{dbh};

die "Incorrect database\n"
    unless $dbh->selectrow_array("SELECT DATABASE()") eq $repo;

my $dataset = $session->dataset("subject");

my @ids = (
    "Shqip\x{00EB}ria",
    "\x{0424}\x{0438}\x{0437}\x{0438}\x{043A}\x{0430}",
    "\x{1F680}",
);

my $cachemap = $session->dataset("cachemap")
    ->create_dataobj({oneshot => "TRUE"});

$cachemap->create_sql_table($dataset);

$db->_cache_from_LIST(
    $cachemap, $dataset, "LIST", undef, \@ids
);

my $table = $db->quote_identifier(
    $cachemap->get_sql_table_name
);

my $rows = $dbh->selectall_arrayref(
    "SELECT * FROM $table ORDER BY pos"
);

sub inspect_string
{
    my ($label, $value) = @_;

    printf "%s UTF8 flag: %s\n",
        $label, utf8::is_utf8($value) ? "ON" : "OFF";

    printf "%s length: %d\n", $label, length($value);

    printf "%s code points: %s\n",
        $label,
        join(" ", map { sprintf("U+%04X", ord($_)) }
            split(//, $value));
}

for my $i (0..$#ids)
{
    my $expected = $ids[$i];
    my $actual = $rows->[$i][1];

    print "\n=== IDENTIFIER ", $i + 1, " ===\n";

    inspect_string("Expected", $expected);
    inspect_string("Retrieved", $actual);

    print "Direct comparison: ",
        $actual eq $expected ? "PASS\n" : "FAIL\n";

    my $decoded = $actual;

    my $result = utf8::decode($decoded);

    print "Decode status: ",
        $result ? "PASS\n" : "FAIL\n";

    inspect_string("Decoded", $decoded);

    print "Decoded comparison: ",
        $decoded eq $expected ? "PASS\n" : "FAIL\n";
}

$cachemap->remove;
$session->terminate;
