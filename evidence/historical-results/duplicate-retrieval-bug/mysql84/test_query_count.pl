use strict;
use warnings;
use EPrints;

my $version = shift @ARGV // die "Specify version";

my $session = EPrints::Session->new(1, "epbench84")
    or die "Cannot open repository";

my $db = $session->get_database;
my $dataset = $session->dataset("eprint");
my $dbh = $db->{dbh};

sub counter
{
    my ($name) = @_;

    my ($key, $value) = $dbh->selectrow_array(
        "SHOW SESSION STATUS LIKE '$name'"
    );

    die "Missing counter: $name"
        unless defined $value;

    return 0 + $value;
}

my @cases = (
    ["single", [5]],
    ["unique_5", [1..5]],
    ["unique_10", [1..10]],
    ["duplicates_10", [5,2,5,1,3,2,4,5,6,1]],
    ["duplicates_100", [map { $_ % 10 + 1 } 0..99]],
    ["duplicates_500", [map { $_ % 10 + 1 } 0..499]],
);

print "version,workload,requested,returned,repeat,selects,questions\n";

foreach my $case (@cases)
{
    my ($name, $ids) = @$case;

    for (1..3)
    {
        my @warmup = $db->get_dataobjs($dataset, @$ids);
    }

    for my $repeat (1..5)
    {
        my $q_before = counter("Questions");
        my $s_before = counter("Com_select");

        my @objects = $db->get_dataobjs(
            $dataset, @$ids
        );

        my $s_after = counter("Com_select");
        my $q_after = counter("Questions");

        printf "%s,%s,%d,%d,%d,%d,%d\n",
            $version,
            $name,
            scalar @$ids,
            scalar @objects,
            $repeat,
            $s_after - $s_before,
            $q_after - $q_before - 3;
    }
}

$session->terminate;
