package BenchmarkRepository;

use strict;
use warnings;
use EPrints;
use EPrints::Test;

{
    no warnings 'redefine';

    *EPrints::Test::get_test_id = sub {
        return "epbench84";
    };
}

1;
