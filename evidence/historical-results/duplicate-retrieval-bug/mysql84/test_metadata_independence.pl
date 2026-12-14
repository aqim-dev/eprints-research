use strict;
use warnings;
use EPrints;
use Test::More;
use Scalar::Util qw(refaddr);
use Storable qw(dclone);

my $session = EPrints::Session->new(1, "epbench84");

BAIL_OUT("Cannot open benchmark repository")
    unless defined $session;

my $db = $session->get_database;
my $dataset = $session->dataset("eprint");

my ($original) = $db->get_dataobjs($dataset, 5);

BAIL_OUT("Synthetic record 5 not found")
    unless defined $original;

my @objects = $db->get_dataobjs($dataset, 5,5,5);

is(scalar @objects, 3, "three objects returned");

BAIL_OUT("Duplicate retrieval failed")
    unless scalar @objects == 3;

my $expected = dclone($original->get_data);

foreach my $i (0..2)
{
    is($objects[$i]->get_id, 5, "object $i: correct ID");

    is_deeply(
        $objects[$i]->get_data,
        $expected,
        "object $i: complete metadata"
    );
}

foreach my $i (0..1)
{
    isnt(
        refaddr($objects[$i]),
        refaddr($objects[$i+1]),
        "independent object references $i"
    );

    isnt(
        refaddr($objects[$i]->get_data),
        refaddr($objects[$i+1]->get_data),
        "independent metadata references $i"
    );
}

my $title = $objects[1]->get_value("title");

$objects[0]->set_value(
    "title",
    "Temporary in-memory mutation"
);

is(
    $objects[1]->get_value("title"),
    $title,
    "second object's title unaffected"
);

is(
    $objects[2]->get_value("title"),
    $title,
    "third object's title unaffected"
);

my $nested_fields = 0;

foreach my $name (sort keys %$expected)
{
    my $value = $expected->{$name};

    next unless ref($value) eq "ARRAY"
        || ref($value) eq "HASH";

    $nested_fields++;

    isnt(
        refaddr($objects[0]->get_data->{$name}),
        refaddr($objects[1]->get_data->{$name}),
        "$name: independent metadata container"
    );

    if(ref($value) eq "ARRAY")
    {
        foreach my $i (0..$#$value)
        {
            next unless ref($value->[$i]) eq "HASH"
                || ref($value->[$i]) eq "ARRAY";

            isnt(
                refaddr(
                    $objects[0]->get_data->{$name}[$i]
                ),
                refaddr(
                    $objects[1]->get_data->{$name}[$i]
                ),
                "$name/$i: independent nested reference"
            );
        }
    }
}

ok($nested_fields > 0, "nested metadata fields tested");

diag("Nested metadata fields: $nested_fields");

my ($fresh) = $db->get_dataobjs($dataset, 5);

is_deeply(
    $fresh->get_data,
    $expected,
    "persistent database metadata unchanged"
);

$session->terminate;

done_testing();
