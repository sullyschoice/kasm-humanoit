# Exact revisions, so a rebuild can't change the editor under saved projects.
HUMANOIT_REV=b802c2a8429c640fa871c23e3491e76a5778f9f4   # 1.4.0
MOTION_REV=6862e0c46298df0671b28d196c2aa86669640d96     # humanoit-ardy

# get_source <github repo> <revision> <folder>
get_source() {
    git init -q "$3"
    git -C "$3" fetch -q --depth 1 "https://github.com/$1.git" "$2"
    git -C "$3" checkout -q FETCH_HEAD
}
