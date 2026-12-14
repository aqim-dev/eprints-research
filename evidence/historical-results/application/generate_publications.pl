use strict;
use warnings;
use EPrints;
use Time::HiRes qw(time);

$| = 1;

my ($repo_id, $target) = @ARGV;

die "Usage: $0 REPOSITORY TARGET_COUNT\n"
    unless defined $repo_id && defined $target;

die "Invalid repository"
    unless $repo_id eq "epbench"
        || $repo_id eq "epbench84";

die "Invalid target"
    unless $target =~ /^\d+$/
        && $target >= 10
        && $target <= 10000;

my $ep = EPrints->new();

my $repo = $ep->repository($repo_id)
    or die "Cannot open repository";

die "Incorrect repository"
    unless $repo->id eq $repo_id;

my $dbh = $repo->get_database->{dbh};

my ($database) =
    $dbh->selectrow_array("SELECT DATABASE()");

die "Incorrect database"
    unless $database eq $repo_id;

my $users = $repo->dataset("user");
my $dataset = $repo->dataset("eprint");

my $user = $users->dataobj(1)
    or die "Benchmark user not found";

die "Incorrect benchmark user"
    unless $user->value("username") eq "benchmark01";

my ($count, $min_id, $max_id) =
    $dbh->selectrow_array(
        "SELECT COUNT(*), MIN(eprintid), MAX(eprintid)
         FROM eprint"
    );

die "Unexpected existing dataset"
    unless $count >= 10
        && $min_id == 1
        && $max_id == $count;

die "Target smaller than existing dataset"
    if $target < $count;

print "Repository: $repo_id\n";
print "Database: $database\n";
print "Existing publications: $count\n";
print "Target publications: $target\n";
print "Publications to create: ", $target-$count, "\n";

my $start = time();

for my $i ($count+1 .. $target)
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

    die "Unexpected record ID"
        unless $record->id == $i;

    my $position = $i % 10;

    if ($position >= 1 && $position <= 8)
    {
        $record->move_to_buffer()
            or die "Buffer transition failed";

        $record->move_to_archive()
            or die "Archive transition failed";
    }
    elsif ($position == 0)
    {
        $record->move_to_buffer()
            or die "Buffer transition failed";
    }

    if ($i % 100 == 0 || $i == $target)
    {
        my $elapsed = time() - $start;

        printf "Progress: %d/%d, elapsed %.2f s\n",
            $i, $target, $elapsed;
    }
}

my ($final_count) = $dbh->selectrow_array(
    "SELECT COUNT(*) FROM eprint"
);

die "Incorrect final publication count"
    unless $final_count == $target;

my $rows = $dbh->selectall_arrayref(
    "SELECT eprint_status, COUNT(*)
     FROM eprint
     GROUP BY eprint_status"
);

my %actual = map { $_->[0] => $_->[1] } @$rows;

my $remainder = $target % 10;
my $blocks = int($target / 10);

my %expected = (
    archive => $blocks * 8
        + ($remainder > 8 ? 8 : $remainder),
    inbox   => $blocks + ($remainder >= 9 ? 1 : 0),
    buffer  => $blocks,
);

foreach my $status (sort keys %expected)
{
    die "Unexpected count for $status"
        unless ($actual{$status} // 0)
            == $expected{$status};

    print "$status: $actual{$status}\n";
}

printf "Generation time: %.3f seconds\n",
    time() - $start;

print "PASS: $target publications verified\n";
