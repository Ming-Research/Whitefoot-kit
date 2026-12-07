# The kit's CI checks

What the kit's checks require of the Whitefoot releases they read.

### decision ci-newest-release-manual
In CI on Linux, mk-check reads the newest Whitefoot release's language package and fails when the first path of the reading list is missing from it.
- rejected: an agent proposed checking only a stand-in release without the manual, not the newest real release; the owner rejected it, because the reading list's path is checked against what is really released (owner's words: 清单指向的文件经过真实核对，不会悄悄指向一个没有发出的路径).
