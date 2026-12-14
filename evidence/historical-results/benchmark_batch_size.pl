use strict;
use warnings;
use EPrints;
use Time::HiRes qw(time);
use List::Util qw(shuffle);

my $repo = $ENV{BENCHMARK_REPO}
    or die "BENCHMARK_REPO required\n";

die "Invalid repository\n"
    unless $repo eq "epbench" || $repo eq "epbench84";

my $session = EPrints::Session->new(1, $repo, 0);
my $db = $session->get_database;
my $dbh = $db->{dbh};

die "Incorrect database selected\n"
    unless $dbh->selectrow_array("SELECT DATABASE()") eq $repo;

my $dataset = $session->dataset("eprint");

my @batches = (1, 10, 50, 100, 250, 500, 1000, 2000);
my @sizes = (2834, 10000, 50000, 100000);

my @experiments;

foreach my $batch (@batches)
{
    foreach my $size (@sizes)
    {
        foreach my $run (1..5)
        {
            push @experiments, [$batch, $size, $run];
        }
    }
}

srand(20261214);
@experiments = shuffle(@experiments);

$| = 1;

print "batch_size,records,run,seconds,inserts,rows_per_second,verified\n";

sub insert_count
{
    return $dbh->selectrow_arrayref(
        "SHOW SESSION STATUS LIKE 'Com_insert'"
    )->[1];
}

foreach my $experiment (@experiments)
{
    my ($batch, $size, $run) = @$experiment;

    local $ENV{EPRINTS_BENCHMARK_BATCH_SIZE} = $batch;

    my @ids = map {
        ($_ * 17) % 10007 + 1
    } (1..$size);

    my $cachemap = $session->dataset("cachemap")
        ->create_dataobj({oneshot => "TRUE"});

    $cachemap->create_sql_table($dataset);

    my $before = insert_count();
    my $start = time();

    $db->_cache_from_LIST(
        $cachemap, $dataset, "LIST", undef, \@ids
    );

    my $elapsed = time() - $start;
    my $inserts = insert_count() - $before;

    my $table = $db->quote_identifier(
        $cachemap->get_sql_table_name
    );

    my $rows = $dbh->selectall_arrayref(
        "SELECT * FROM $table ORDER BY pos"
    );

    die "Incorrect row count\n"
        unless scalar(@$rows) == $size;

    for my $i (0..$#ids)
    {
        die "Incorrect row at position $i\n"
            unless $rows->[$i][0] == $i + 1
                && $rows->[$i][1] eq $ids[$i];
    }

    my $expected = int(($size + $batch - 1) / $batch);

    die "Incorrect INSERT count\n"
        unless $inserts == $expected;

    $cachemap->remove
        or die "Cache cleanup failed\n";

    printf "%d,%d,%d,%.6f,%d,%.2f,PASS\n",
        $batch, $size, $run, $elapsed,
        $inserts, $size / $elapsed;
}

$session->terminate;
