## Overview

This application `cm.sh` (Carpentries Manager) is a `bash` script to manage collaborators on a GitHub repository. Use this script for Git workshops where a large group should be added as collaborators on a repository to practice pull requests.

## Usage

```
Usage: cm.sh [command] [option ...] org-name repo-name

  Commands
    add                    add GitHub collaborators
    remove                 remove approved and invited GitHub collaborators
    list-active            list all active collaborators
    list-invited           list all invited collaborators

  Options
    org-name               GitHub organisation name
    repo-name              GitHub repository name
    -f, --filename         file containing GitHub collaborator names

The program reads the names of collaborators to add to the repository from standard input, one collaborator per line.
```

The application expects the user to be logged into GitHub CLI using `gh auth login` (see below). If the user is not logged in, the application will ask the user if they want to be logged in, then will run `gh auth login`. `gh` CLI version 2.95 or later is required (the application will check this).

## Example use cases
Output from the shell indicated by:
```
{
   ...
}
```
Multiple arguments (GitHub usernames) can be entered when adding through `stdin`.
Exit the interactive command with CTRL+D keys 
```^D```

### Adding collaborators to a repository from a file
```
$ echo -e "name1\nname2\nname3" > names.txt
$ /bin/bash cm.sh add -f names.txt NewcastleRSE-Training countries
{
    ...
}
$
```
### Adding collaborators from a file through `stdin`
```
$ echo -e "name1\nname2\nname3" > names.txt
$ /bin/bash cm.sh add NewcastleRSE-Training countries < names.txt
{
    ...
}
$
```
### Adding collaborators through `stdin`
```
$ /bin/bash cm.sh add NewcastleRSE-Training countries
name1
{
    ...
}
name2
{
    ...
}
name3
{
    ...
}
^D
$
```
### Removing a collaborator
```
$ /bin/bash cm.sh remove NewcastleRSE-Training countries
name1
^D
$
```
Removing collaborators is not needed if one [resets the repository](https://github.com/NclRSE-Training/CarpentriesWorkshops/issues/76).
### Listing invited collaborators
```
$ /bin/bash cm.sh list-invited NewcastleRSE-Training countries
"name2"
"name3"
```
### Listing active collaborators
```
$ /bin/bash cm.sh list-active NewcastleRSE-Training countries
"repo-owner"
```
## GitHub CLI commands
See the [Github REST documentation](https://docs.github.com/en/rest/). Consult ths script for the REST commands used in managing the repository.
## `gh auth login`
```
$ gh auth login
? Where do you use GitHub? GitHub.com
? What is your preferred protocol for Git operations on this host? SSH
? Upload your SSH public key to your GitHub account? Skip
? How would you like to authenticate GitHub CLI? Login with a web browser

! First copy your one-time code: 1AF9-F9E4
Press Enter to open https://github.com/login/device in your browser... 
Opening in existing browser session.
```

<img width="579" height="738" alt="Screenshot from 2026-04-07 21-16-34" src="https://github.com/user-attachments/assets/c9c50358-5cd1-4299-86f5-4bac51865d03" />
