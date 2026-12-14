use strict;
use warnings;
use EPrints;
use Time::HiRes qw(time);

my $version = shift @ARGV // die "Specify version";

die "Invalid version"
    unless $version eq "original"
        || $version eq "fixed";

my $session = EPrints::Session->new(1, "epbench84")
    or die "Cannot open benchmark repository";

my $db = $session->get_database;
my $dataset = $session->dataset("eprint");

my @cases = (
    ["single", [5]],
    ["unique_5", [1..5]],
    ["unique_10", [1..10]],
    ["duplicates_10", [5,2,5,1,3,2,4,5,6,1]],
    ["duplicates_100", [map { $_ % 10 + 1 } 0..99]],
    ["duplicates_500", [map { $_ % 10 + 1 } 0..499]],
);

print "version,workload,requested,returned,repeat,elapsed_seconds,verified\n";

foreach my $case (@cases)
{
    my ($name, $ids) = @$case;

    my @expected = @$ids;

    if($version eq "original")
    {
        my %seen;

        @expected = reverse grep {
            !$seen{$_}++
        } reverse @$ids;
    }

    for my $repeat (-2..30)
    {
        my $start = time();

        my @objects = $db->get_dataobjs(
            $dataset, @$ids
        );

        my $elapsed = time() - $start;

        my @actual = map {
            0+$_->get_id
        } @objects;

        die "Unexpected result: $version $name"
            unless join(",", @actual)
                eq join(",", @expected);

        next if $repeat <= 0;

        printf "%s,%s,%d,%d,%d,%.9f,PASS\n",
            $version,
            $name,
            scalar @$ids,
            scalar @objects,
            $repeat,
            $elapsed;
    }
}

$session->terminate;
