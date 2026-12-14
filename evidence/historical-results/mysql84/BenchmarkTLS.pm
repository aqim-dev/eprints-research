package BenchmarkTLS;

use strict;
use warnings;
use DBI;

my $original = \&DBI::connect_cached;

{
    no warnings 'redefine';

    *DBI::connect_cached = sub {
        my ($class, $dsn, $user, $pass, $attr) = @_;

        if (
            defined($dsn) &&
            $dsn =~ /^DBI:mysql:/i &&
            $dsn =~ /(?:^|[:;])database=epbench84(?:;|$)/ &&
            $dsn =~ /;host=127\.0\.0\.1(?:;|$)/ &&
            $dsn =~ /;port=3307(?:;|$)/
        )
        {
            $attr = {
                %{ $attr || {} },
                mysql_ssl => 1,
                mysql_ssl_ca_file =>
                    "/tmp/eprints-mysql84-custom-tls/ca.pem",
                mysql_ssl_verify_server_cert => 1,
            };
        }

        return $original->(
            $class, $dsn, $user, $pass, $attr
        );
    };
}

1;
