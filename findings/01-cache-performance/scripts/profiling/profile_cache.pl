use strict;
use warnings;
use EPrints;
use Time::HiRes qw(time);
use JSON::PP;

my $repo = $ENV{BENCHMARK_REPO}
    or die "BENCHMARK_REPO required\n";

die "Invalid benchmark repository\n"
    unless $repo eq "epbench" || $repo eq "epbench84";

my $size = shift @ARGV;

die "Invalid workload\n"
    unless defined $size
        && $size =~ /^[1-9][0-9]*$/
        && $size <= 100000;

my $session = EPrints::Session->new(1, $repo, 0);
my $db = $session->get_database;
my $dbh = $db->{dbh};

die "Incorrect database selected\n"
    unless $dbh->selectrow_array("SELECT DATABASE()") eq $repo;

my $dataset = $session->dataset("eprint");

my @ids = map {
    ($_ * 17) % 10007 + 1
} (1..$size);

my $cachemap = $session->dataset("cachemap")
    ->create_dataobj({oneshot => "TRUE"});

$cachemap->create_sql_table($dataset)
    or die "Cache table creation failed\n";

sub insert_count {
    return $dbh->selectrow_arrayref(
        "SHOW SESSION STATUS LIKE 'Com_insert'"
    )->[1];
}

sub memory_status {
    open my $fh, "<", "/proc/self/status"
        or die "Cannot read process status: $!";

    my %memory;

    while (<$fh>) {
        if (/^(VmRSS|VmHWM):\s+(\d+)/) {
            $memory{$1} = 0 + $2;
        }
    }

    close $fh;
    return \%memory;
}

my $memory_before = memory_status();
my $inserts_before = insert_count();

my ($user_before, $system_before) = times();
my $start = time();

$db->_cache_from_LIST(
    $cachemap,
    $dataset,
    "LIST",
    undef,
    \@ids
);

my $elapsed = time() - $start;
my ($user_after, $system_after) = times();

my $memory_after = memory_status();
my $inserts_after = insert_count();

my $table = $db->quote_identifier(
    $cachemap->get_sql_table_name
);

my $rows = $dbh->selectall_arrayref(
    "SELECT * FROM $table ORDER BY pos"
);

die "Incorrect row count\n"
    unless scalar(@$rows) == $size;

for my $i (0..$#ids) {
    die "Incorrect row at position $i\n"
        unless $rows->[$i][0] == $i + 1
            && $rows->[$i][1] eq $ids[$i];
}

$cachemap->remove
    or die "Cache cleanup failed\n";

my %result = (
    repository       => $repo,
    records          => $size,
    elapsed_seconds  => $elapsed,
    user_cpu_seconds => $user_after - $user_before,
    sys_cpu_seconds  => $system_after - $system_before,
    rss_before_kb    => $memory_before->{VmRSS},
    rss_after_kb     => $memory_after->{VmRSS},
    hwm_before_kb    => $memory_before->{VmHWM},
    hwm_after_kb     => $memory_after->{VmHWM},
    inserts          => $inserts_after - $inserts_before,
    rows_per_second  => $size / $elapsed,
    verified         => "PASS"
);

$session->terminate;

print JSON::PP->new->canonical->pretty->encode(\%result);
