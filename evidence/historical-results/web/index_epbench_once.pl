use strict;
use warnings;
use EPrints;
use EPrints::Index::Daemon;

{
    package BenchmarkIndexer;

    our @ISA = ("EPrints::Index::Daemon");

    sub get_all_sessions
    {
        my ($self) = @_;

        my $ep = EPrints->new();

        my $repo = $ep->repository("epbench")
            or die "Cannot open epbench";

        die "Incorrect repository"
            unless $repo->id eq "epbench";

        die "Indexing disabled"
            unless $repo->config("index");

        return ($repo);
    }
}

my $daemon = BenchmarkIndexer->new(
    once     => 1,
    loglevel => 3,
    noise    => 1,
    timeout  => 120,
);

die "One-time mode not enabled"
    unless $daemon->{once};

print "Starting isolated epbench indexer\n";

$daemon->run_index();

print "Indexer finished\n";
