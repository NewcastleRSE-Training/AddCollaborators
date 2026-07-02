#!/bin/bash

###############################################################################
# Debugging
###############################################################################
#set -x
PS4='${xchars:-+} ${BASH_SOURCE}:${LINENO} (${FUNCNAME[@]}) + ' # full stack

###############################################################################
# Autheticate with GitHub
###############################################################################
authenticate () {
	version=$(gh --version | head -1 | cut -d " " -f 3)
	if test $? -eq 127
	then
        exit 1
	fi
	maj=$(echo ${version} | cut -d. -f 1)
	min=$(echo ${version} | cut -d. -f 2)
	pat=$(echo ${version} | cut -d. -f 3)
	if ! test ${maj} -ge 2 && ${min} -ge 95
	then
		exit 1
	fi

	if test -n $(gh auth token)
	then
		read -r -p "No GihHub auth token found, do you want to log in? [Y/n] " response
		response=${response,,}
		if [[ "${response}" =~ ^(yes|y|)$ ]]
		then
	        gh auth login
		else
			exit 1
		fi
	fi
}

###############################################################################
# Add a collaborator to the repo
###############################################################################
add_collaborator () {
	echo gh api --method PUT \
	       -H "Accept: application/vnd.github+json2" \
		   /repos/${1}/${2}/collaborators/${3} \
		   -f permission='write'
}

###############################################################################
# argv object, data and methods
# Remember arrays are zero-indexed while function arguments start at $1
###############################################################################
argv=("$@")
argv_shift () {
	declare n=${1:-1}
	argv=( "${argv[@]:$n}" )
}

argv_set () {
    argv=("$@")
}

parse_keyopt () {
	#echo ${argv[1]}
    if test -n "${argv[1]}" && test ${argv[1]:0:1} != "-"
    then
        optarg="${argv[1]}"
        argv_shift 2
	else
        printf "Value required after option ${argv[0]}\n" >&2
    exit 1
	fi
}

display_help () {
	echo "Usage: ${0} [option ...] org-name repo-name" >&2
	echo "" >&2
	echo "    org-name                   GitHub organisation name" >&2
	echo "    repo-name                  GitHub repository name" >&2
	echo "    -f, --filename             file containing GitHub user names" >&2
	echo "" >&2
	echo "The program reads the names of collaborators to add to the" >&2
	echo "repository from standard input, one collaborator per line." >&2
	echo "" >&2
	exit 1
}

parse_opts () {
	posopts=""
    while (( ${#argv[@]} ))
    do
	    case "${argv[0]}" in
            -f|--filename)
				parse_keyopt
				filename=${optarg}
		        ;;
            -h|--help)
	            display_help
		        ;;
            -*|--*=) # Invalid options
		        echo "Invalid option ${1}" >&2
				exit 1
		        ;;
			*)
				posopts="${posopts} ${argv[0]}"
				argv_shift 1
				;;
        esac
    done
	eval set -- "${posopts}"
}

parse_cmd () {
	case "${argv[0]}" in
		add)
			cmd=add_collaborator
			;;
		remove)
			cmd=remove_collaborator
			;;
        *) # Invalid options
	        echo "Invalid command ${argv[0]}" >&2
			exit 1
	        ;;
	esac
}

###############################################################################
# Main
###############################################################################
argv_set "$@"
parse_cmd
parse_opts

if test ${#} -lt 2
then
    printf "Missing required parameter\n"
	exit 1
fi
orgname=${1}
reponame=${2}

#printf "username ${username}\n"
#printf "filename ${filename}\n"
#printf "reponame ${reponame}\n"

if test ! $(gh auth token)
then
	authenticate
fi

src="${filename:-/dev/stdin}"
while read line
do
    add_collaborator ${orgname} ${reponame} ${line}
done < ${src}

