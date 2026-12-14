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
    ["ascending", [1..10], "eprintid", [1..10]],
    ["descending", [1..10], "-eprintid", [reverse 1..10]],
    ["shuffled ascending", [5,2,9,1], "eprintid", [1,2,5,9]],
    ["shuffled descending", [5,2,9,1], "-eprintid", [9,5,2,1]],
    ["unordered", [5,2,9,1], undef, [5,2,9,1]],
    ["empty ascending", [], "eprintid", []],
    ["empty descending", [], "-eprintid", []],
    ["single ascending", [5], "eprintid", [5]],
    ["single descending", [5], "-eprintid", [5]],
    ["duplicates ascending", [5,2,5,1], "eprintid", [1,2,5,5]],
    ["duplicates descending", [5,2,5,1], "-eprintid", [5,5,2,1]],
);

foreach my $case (@cases)
{
    my ($name, $input, $order, $expected) = @$case;

    my $list = EPrints::List->new(
        session => $session,
        dataset => $dataset,
        ids => [@$input],
        order => $order,
        keep_cache => 1,
    );

    my $cache_id = $list->get_cache_id;
    my $cachemap = $db->get_cachemap($cache_id);

    my @cached = $db->get_cache_ids(
        $dataset, $cachemap, 0, undef
    );

    is_deeply(
        [map { 0+$_ } @cached],
        $expected,
        "$name: database cache order"
    );

    is_deeply(
        [map { 0+$_ } @{$list->ids}],
        $expected,
        "$name: List API order"
    );

    is(
        $list->count,
        scalar @$expected,
        "$name: record count"
    );

    my @mapped;

    $list->map(sub {
        my ($session, $dataset, $item) = @_;
        push @mapped, 0+$item->get_id;
    });

    is_deeply(
        \@mapped,
        $expected,
        "$name: object iteration order"
    );

    my @page = @$expected > 1
        ? @$expected[1..($#$expected < 3 ? $#$expected : 3)]
        : ();

    is_deeply(
        [map { 0+$_ } @{$list->ids(1,3)}],
        \@page,
        "$name: pagination"
    );

    $list->dispose;
    $db->drop_cache($cache_id);
}

$session->terminate;

done_testing();
