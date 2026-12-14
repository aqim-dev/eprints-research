use strict;
use warnings;

use EPrints;
use EPrints::Test;
use Test::More;

my $session = EPrints::Test::get_test_session(0);
my $db = $session->get_database;
my $dbh = $db->{dbh};

my $dataset = $session->dataset("eprint");

foreach my $engine ("InnoDB", "MyISAM")
{
    foreach my $raise_error (0, 1)
    {
        my $label = "$engine/RaiseError=$raise_error";

        my $cachemap = $session->dataset("cachemap")
            ->create_dataobj({
                oneshot => "TRUE",
            });

        $cachemap->create_sql_table($dataset);

        my $name = $cachemap->get_sql_table_name;
        my $table = $db->quote_identifier($name);

        $dbh->do("ALTER TABLE $table ENGINE=$engine");

        # Force a duplicate primary key in the second batch.
        $dbh->do("INSERT INTO $table VALUES (501, 999)");

        my @ids = (1..1001);

        my ($success, $error);

        {
            local $EPrints::die_on_abort = 1;
            local $dbh->{RaiseError} = $raise_error;
            local $dbh->{PrintError} = 0;

            $success = eval {
                $db->_cache_from_LIST(
                    $cachemap,
                    $dataset,
                    "LIST",
                    undef,
                    \@ids
                );
                1;
            };

            $error = $@;
        }

        ok(!$success, "$label failed as expected");

        like(
            $error,
            qr/duplicate/i,
            "$label duplicate key error reported"
        );

        my ($first_batch) = $dbh->selectrow_array(
            "SELECT COUNT(*) FROM $table WHERE pos <= 500"
        );

        is(
            $first_batch,
            500,
            "$label first batch preserved"
        );

        my ($later_batch) = $dbh->selectrow_array(
            "SELECT COUNT(*) FROM $table WHERE pos > 1000"
        );

        is(
            $later_batch,
            0,
            "$label no subsequent batch executed"
        );

        ok(
            $cachemap->remove,
            "$label cachemap removed"
        );

        ok(
            !$db->has_table($name),
            "$label cache table removed"
        );
    }
}

$session->terminate;

done_testing();
