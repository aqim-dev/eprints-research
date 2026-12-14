use strict;
use warnings;
use EPrints;
use Test::More;

my $session = EPrints::Session->new(1, "epbench84");

BAIL_OUT("Cannot open benchmark repository")
    unless defined $session;

my $db = $session->get_database;
my $dataset = $session->dataset("eprint");

my @cases = (
    ["empty", [], []],
    ["single", [5], [5]],
    ["unique ascending", [1,2,5], [1,2,5]],
    ["unique shuffled", [5,2,1], [5,2,1]],
    ["adjacent duplicates", [5,5], [5,5]],
    ["separated duplicates", [5,2,5,1], [5,2,5,1]],
    ["multiple duplicates", [5,2,5,2,5], [5,2,5,2,5]],
    ["all identical", [5,5,5,5], [5,5,5,5]],
    ["missing record", [5,999999,2], [5,2]],
    ["duplicates and missing", [5,999999,5,2], [5,5,2]],
);

foreach my $case (@cases)
{
    my ($name, $input, $expected) = @$case;

    my @objects = $db->get_dataobjs(
        $dataset, @$input
    );

    my @actual = map { 0+$_->get_id } @objects;

    diag("Case: $name");
    diag("Input:    [" . join(",", @$input) . "]");
    diag("Expected: [" . join(",", @$expected) . "]");
    diag("Actual:   [" . join(",", @actual) . "]");

    is_deeply(
        \@actual,
        $expected,
        "$name: object sequence"
    );

    is(
        scalar @objects,
        scalar @$expected,
        "$name: object count"
    );
}

$session->terminate;

done_testing();
