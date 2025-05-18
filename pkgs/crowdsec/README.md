Crowdsec has a "hub" which contains all the rulesets used for parsing etc.
The activated hub items get symlinked from the "hub" folder into the "config" directory.
But when it gets symlinked, the directory structure changes from a `${type}/${user}/` structure into `${type}/${stage}?` structure for some reason.
And also, if the destination of the links live outside of the provided hub folder, they are ignored.

Some of the items require data files which are basically arbitrary data that do not have hashes attached to them and get downloaded from a link embedded within hub items. These can range from mmdb files and variables patches to apply to programs. Everything except the mmdb seems to be static and can be found in crowdsec's data repository.
