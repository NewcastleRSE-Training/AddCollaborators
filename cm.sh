#!/bin/bash

###############################################################################
# Debugging
###############################################################################
_debug=false
#set -x
PS4='${xchars:-+} ${BASH_SOURCE}:${LINENO} (${FUNCNAME[@]}) + ' # full stack

debug () {
    ${_debug} && ${@}
}

###############################################################################
# Autheticate with GitHub
###############################################################################
authenticate () {
	version=$(gh --version | head -1 | cut -d " " -f 3)
	if test $? -eq 127 # Command not found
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
# Add a collaborator to or remove a collaborator from the repo
###############################################################################
# Add a collaborator
add_collaborator () {
	gh api --method PUT \
	    -H "Accept: application/vnd.github+json2" \
	    /repos/${1}/${2}/collaborators/${3} \
		-f permission='write'
}

# Remove both approved and pending collaborators
remove_collaborator () {
	gh api --method DELETE \
	    -H "Accept: application/vnd.github+json2" \
		/repos/${1}/${2}/collaborators/${3}
	iid=$(gh api --method GET \
	    -H "Accept: application/vnd.github+json2" \
		/repos/${1}/${2}/invitations \
		| jq ".[[.[].invitee.login] | index(\"${3}\")].id" 2> /dev/null)
	res=$?
	debug echo ${iid}
	if test ${res} -eq 0
	then
	    gh api --method DELETE \
	        -H "Accept: application/vnd.github+json2" \
		    /repos/${1}/${2}/invitations/${iid}
	else
		printf "User \"${3}\" not a collaborator for ${1}/${2}\n"
	fi
}

# List collaborators
list_all_active () {
	gh api --method GET \
	    -H "Accept: application/vnd.github+json2" \
		/repos/${1}/${2}/collaborators \
		| jq ".[].login"
}

list_all_invited () {
	gh api --method GET \
	    -H "Accept: application/vnd.github+json2" \
		/repos/${1}/${2}/invitations \
		| jq ".[].invitee.login"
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
	debug echo ${argv[1]}
    if test -n "${argv[1]}" && test ${argv[1]:0:1} != "-"
    then
        optarg="${argv[1]}"
        argv_shift 2
	else
        printf "Value required after option ${argv[0]}" >&2
		display_mini_help
    exit 1
	fi
}

display_help () {
	echo "Usage: ${0} [command] [option ...] org-name repo-name" >&2
	echo "" >&2
	echo "  Commands" >&2
	echo "    add                    add GitHub collaborators" >&2
	echo "    remove                 remove approved and invited GitHub collaborators" >&2
	echo "    list-active            list all active collaborators" >&2
	echo "    list-invited           list all invited collaborators" >&2
	echo "" >&2
	echo "  Options" >&2
	echo "    org-name               GitHub organisation name" >&2
	echo "    repo-name              GitHub repository name" >&2
	echo "    -f, --filename         file containing GitHub collaborator names" >&2
	echo "" >&2
	echo "The program reads the names of collaborators to add to the" >&2
	echo "repository from standard input, one collaborator per line." >&2
	echo "" >&2
	exit 1
}

display_mini_help () {
	printf " (\"${0} --help\" for help)\n" >&2
}

parse_opts () {
	posopts=""
    while (( ${#argv[@]} ))
    do
		debug echo "${argv[0]}"
	    case "${argv[0]}" in
            -f|--filename)
				parse_keyopt
				filename=${optarg}
		        ;;
            -h|--help)
	            display_help
		        ;;
            -*|--*=) # Invalid options
				printf "Invalid option ${argv[0]}" >&2
				display_mini_help
				exit 1
		        ;;
			*)
				posopts="${posopts} ${argv[0]}"
				argv_shift 1
				;;
        esac
    done
}

parse_cmd () {
	case "${argv[0]}" in
		add)
			cmd=add_collaborator
			argv_shift 1
			return 0
			;;
		remove)
			cmd=remove_collaborator
			argv_shift 1
			return 0
			;;
		list-active)
			cmd=list_all_active
			argv_shift 1
			return 0
			;;
		list-invited)
			cmd=list_all_invited
			argv_shift 1
			return 0
			;;
        *) # Invalid options
			cmd="${argv[0]}"
			return 1
	        ;;
	esac
}

###############################################################################
# Main
###############################################################################
argv_set "$@"
parse_cmd
valid_cmd=$?
parse_opts
if test ${valid_cmd} != 0
then
	printf "Invalid command ${cmd}" >&2
	display_mini_help
	exit 1
fi
eval set -- "${posopts}"

if test ${#} -lt 2
then
    printf "Missing required parameter"
	display_mini_help
	exit 1
fi
orgname=${1}
reponame=${2}

debug printf "username ${username}\n"
debug printf "filename ${filename}\n"
debug printf "reponame ${reponame}\n"

if test ! $(gh auth token)
then
	authenticate
fi

# Command execution
case "${cmd}" in
	list_all_active|list_all_invited)
		${cmd} ${orgname} ${reponame}
		;;
	add_collaborator|remove_collaborator)
        src="${filename:-/dev/stdin}"
        while read line
        do
            ${cmd} ${orgname} ${reponame} ${line}
        done < ${src}
		;;
esac

