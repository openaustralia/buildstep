use strict;
use warnings;

use Database::DumpTruck;
use HTML::TreeBuilder;

my $tree = HTML::TreeBuilder->new_from_content('<h1>hello from perl</h1>');
my $dt = Database::DumpTruck->new({dbname => 'data.sqlite', table => 'data'});
$dt->insert([{name => $tree->look_down(_tag => 'h1')->as_text}]);
