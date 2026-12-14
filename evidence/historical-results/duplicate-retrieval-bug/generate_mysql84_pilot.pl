use strict;
use warnings;
use EPrints;

$| = 1;

my $ep = EPrints->new();
my $repo = $ep->repository("epbench84")
    or die "Cannot open benchmark repository";

die "Incorrect repository"
    unless $repo->id eq "epbench84";

my $users = $repo->dataset("user");
my $dataset = $repo->dataset("eprint");

my $user = $users->dataobj(1)
    or die "Benchmark user not found";

die "Incorrect benchmark user"
    unless $user->value("username") eq "benchmark01";

for my $i (1..10)
{
    my $title = sprintf(
        "Benchmark Research Publication %05d", $i
    );

    my $record = $dataset->create_dataobj({
        eprint_status => "inbox",
        userid        => 1,
        type          => "article",
        title         => $title,
        abstract      => "Synthetic research publication for EPrints performance benchmarking.",
        creators      => [
            {
                name => {
                    family => "Benchmark",
                    given  => "Researcher"
                }
            }
        ],
        date          => 2000 + ($i % 27),
        publication   => "Synthetic Research Journal",
    });

    die "Creation failed for record $i"
        unless defined $record;

    if ($i <= 8)
    {
        $record->move_to_buffer()
            or die "Buffer transition failed";

        $record->move_to_archive()
            or die "Archive transition failed";
    }
    elsif ($i == 10)
    {
        $record->move_to_buffer()
            or die "Buffer transition failed";
    }

    print join(",",
        $i,
        $record->id,
        $record->value("eprint_status"),
        $record->value("title")
    ), "\n";
}

print "PASS: 10 pilot publications created\n";
