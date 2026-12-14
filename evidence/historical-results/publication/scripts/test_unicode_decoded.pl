use strict;
use warnings;
use utf8;
use EPrints;
use Test::More;
use Encode qw(encode);

my $repo = $ENV{BENCHMARK_REPO}
    or die "BENCHMARK_REPO is required\n";

die "Not a benchmark repository\n"
    unless $repo eq "epbench" || $repo eq "epbench84";

my $session = EPrints::Session->new(1, $repo, 0);
my $db = $session->get_database;
my $dbh = $db->{dbh};

my ($database, $version) =
    $dbh->selectrow_array("SELECT DATABASE(), VERSION()");

die "Incorrect database selected\n"
    unless $database eq $repo;

diag("Repository: $repo");
diag("Database: $database");
diag("Version: $version");

my $dataset = $session->dataset("subject");

my @basic = (
    "Physics",
    "Shqipëria",
    "Çështje",
    "Македонија",
    "Физика",
    "Überprüfung",
    "Straße",
    "Ελληνικά",
    "العربية",
    "中文",
    "日本語",
    "한국어",
    "Café",
    "Cafe\x{0301}",
    "O'Reilly",
    'double"quote',
    'back\slash',
    "with space",
);

my @extended = (
    @basic,
    "Physics\x{1F680}",
    "\x{1F600}",
    "\x{1D11E}",
    "\x{20000}",
);

foreach my $engine ("InnoDB", "MyISAM")
{
    foreach my $group ("basic", "extended")
    {
        my @examples = $group eq "basic"
            ? @basic : @extended;

        foreach my $size (1, 499, 500, 501, 2834)
        {
            my $label = "$engine/$group/$size";

            my @ids = map {
                $examples[($_ - 1) % scalar(@examples)]
            } (1..$size);

            my $cachemap = $session->dataset("cachemap")
                ->create_dataobj({
                    oneshot => "TRUE",
                });

            $cachemap->create_sql_table($dataset);

            my $table = $db->quote_identifier(
                $cachemap->get_sql_table_name
            );

            $dbh->do("ALTER TABLE $table ENGINE=$engine")
                or die $dbh->errstr;

            my ($success, $error);

            {
                local $EPrints::die_on_abort = 1;
                local $dbh->{RaiseError} = 1;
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

            ok($success, "$label insertion");

            if ($success)
            {
                my $rows = $dbh->selectall_arrayref(
                    "SELECT * FROM $table ORDER BY pos"
                );

                foreach my $row (@$rows)
                {
                    if (defined $row->[1])
                    {
                        utf8::decode($row->[1])
                            or die "Invalid UTF-8 returned by database";
                    }
                }

                my $columns = $dbh->selectall_arrayref(
                    "SHOW COLUMNS FROM $table"
                );

                my $id_column = $db->quote_identifier(
                    $columns->[1][0]
                );

                my $hex_rows = $dbh->selectall_arrayref(
                    "SELECT pos, HEX($id_column)
                     FROM $table ORDER BY pos"
                );

                my @expected = map {
                    [$_ + 1, $ids[$_]]
                } (0..$#ids);

                my @expected_hex = map {
                    [
                        $_ + 1,
                        uc(unpack("H*",
                            encode("UTF-8", $ids[$_])))
                    ]
                } (0..$#ids);

                is(
                    scalar(@$rows),
                    $size,
                    "$label row count"
                );

                is_deeply(
                    $rows,
                    \@expected,
                    "$label Unicode round trip"
                );

                is_deeply(
                    $hex_rows,
                    \@expected_hex,
                    "$label exact UTF-8 bytes"
                );
            }
            else
            {
                diag("$label insertion error: $error");

                fail("$label row count");
                fail("$label Unicode round trip");
                fail("$label exact UTF-8 bytes");
            }

            ok(
                $cachemap->remove,
                "$label cleanup"
            );
        }
    }
}

$session->terminate;
done_testing();
