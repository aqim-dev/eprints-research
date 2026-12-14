use strict;
use warnings;

use EPrints;
use EPrints::Test;
use Time::HiRes qw(time);

my $session = EPrints::Test::get_test_session(0);
my $db = $session->get_database;
my $dataset = $session->get_repository->get_dataset("eprint");

my @sizes = (0, 1, 499, 500, 501, 1000, 2834, 10000, 50000, 100000);
my $repeats = 3;

print "records,run,seconds,verified\n";

foreach my $n (@sizes)
{
    my @ids = map { ($_ * 17) % 10007 + 1 } (1..$n);

    for my $run (1..$repeats)
    {
        my $cachemap = $session->get_repository
            ->get_dataset("cachemap")
            ->create_object($session, {
                lastused => int(time()),
                searchexp => "performance benchmark",
                oneshot => "TRUE",
            });

        $cachemap->create_sql_table($dataset);

        my $start = time();

        $db->_cache_from_LIST(
            $cachemap,
            $dataset,
            "LIST",
            undef,
            \@ids
        );

        my $elapsed = time() - $start;

        my $table = $db->quote_identifier(
            $cachemap->get_sql_table_name
        );

        my $rows = $db->{dbh}->selectall_arrayref(
            "SELECT * FROM $table ORDER BY pos"
        );

        die "Incorrect row count\n"
            unless scalar(@$rows) == $n;

        for my $i (0..$#ids)
        {
            die "Incorrect position or ID at row $i\n"
                unless $rows->[$i][0] == $i + 1
                && $rows->[$i][1] eq $ids[$i];
        }

        printf "%d,%d,%.6f,PASS\n",
            $n, $run, $elapsed;

        $cachemap->remove;
    }
}

$session->terminate;
