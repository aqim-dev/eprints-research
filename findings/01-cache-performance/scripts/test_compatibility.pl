use strict;
use warnings;

use EPrints;
use EPrints::Test;
use Test::More;
use Time::HiRes qw(time);

my $session = EPrints::Test::get_test_session(0);
my $db = $session->get_database;
my $dbh = $db->{dbh};

sub insert_count
{
    my $row = $dbh->selectrow_arrayref(
        "SHOW SESSION STATUS LIKE 'Com_insert'"
    );

    die "Cannot read Com_insert" unless defined $row;

    return $row->[1];
}

foreach my $engine ("InnoDB", "MyISAM")
{
    foreach my $dataset_name ("eprint", "subject")
    {
        my $dataset = $session->dataset($dataset_name);

        foreach my $n (0, 1, 499, 500, 501, 2834)
        {
            my @ids;

            if ($dataset_name eq "eprint")
            {
                @ids = map { $_ % 97 + 1 } (1..$n);
            }
            else
            {
                my @examples = (
                    "ROOT",
                    "Physics",
                    "A-123",
                    "A_B",
                    "O'Reilly",
                    'double"quote',
                    'back\slash',
                    "with space",
                    "100%",
                    "duplicate"
                );

                @ids = map {
                    $examples[($_ - 1) % scalar(@examples)]
                } (1..$n);
            }

            my $cachemap = $session->dataset("cachemap")
                ->create_dataobj({
                    oneshot => "TRUE",
                });

            $cachemap->create_sql_table($dataset);

            my $table = $db->quote_identifier(
                $cachemap->get_sql_table_name
            );

            $dbh->do("ALTER TABLE $table ENGINE=$engine");

            my $before = insert_count();
            my $start = time();

            $db->_cache_from_LIST(
                $cachemap,
                $dataset,
                "LIST",
                undef,
                \@ids
            );

            my $elapsed = time() - $start;
            my $after = insert_count();

            my $executions = $after - $before;
            my $expected = int(($n + 499) / 500);

            my $rows = $dbh->selectall_arrayref(
                "SELECT * FROM $table ORDER BY pos"
            );

            my @expected_rows = map {
                [$_ + 1, $ids[$_]]
            } (0..$#ids);

            my $label = "$engine/$dataset_name/$n";

            is(
                scalar(@$rows),
                $n,
                "$label row count"
            );

            is_deeply(
                $rows,
                \@expected_rows,
                "$label positions and IDs"
            );

            is(
                $executions,
                $expected,
                "$label SQL execution count"
            );

            diag(sprintf(
                "%s: %.6f seconds, %d INSERTs",
                $label,
                $elapsed,
                $executions
            ));

            $cachemap->remove;
        }
    }
}

$session->terminate;

done_testing();
