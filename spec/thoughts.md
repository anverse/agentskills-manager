
## Package manager for agentskills

This project is about creating a package manager for agentskills. The goal is to provide a simple and easy-to-use tool for managing agentskills.

It solves the pain of manually downloading and installing agentskills from various sources, as well as managing dependencies between them. It also provides a way to easily update and remove agentskills.

The value of this tool comparing to other tools is the declarative config file approach.

Most of the guidance I already put in the readme. You can use this as the baseline.

## Package manager sources

For the start I would only rely on git. It seems straight forward.
It should support both ssh and https protocols.
It relies on the basics and therefore support various git servers. In the future we might add shorthands for certain git providers.

In the future it might be handy to support other source (eg. file) as well. But for now we KISS.

## Package manager name

see [naming.md](naming.md)

## Config file type

Possible options: JSON, YAML, TOML, etc.

I go with YAML because it easier to read, shorter, better known and more widely used than TOML. JSON is also widely used, but it is more verbose and harder to read. YAML is also more flexible and allows for comments, which is useful for configuration files.

---

some things to discuss form the readme:

agents have to be listed in global config.
that's noot good. because if I have just on eskill I want to install at a single agent, I have to add it globally and set on all the other skills custom agents where this single one is not defined.

how it should be handled:
globals agents list acts as a default. if nothing in the skill specified, use the default.
and within the skill definition, there can be the agent config applied again.
if given, use this one only, overwrite the defaults (don't merge!).


regarding agentskills.yml file name:

This filenames seems to make sense. till, I want to check some more ideas for filenames:
- .agentskills.yml
- .agentskills
- skills.yml
- .skills

I believe the one already in the readme makes most sense and aligns with the other package managers.
It also provides the options to add options to use json, toml, etc. later.
also with this yml is already covered and it does not need a custom language server so that IDEs know how to process eg. .agentskills file.

----

regarding the skills array definition:

I also want to link directories on disk. may it be local or globals paths.
This is very important for the following:

First I thought, well when someone uses this tool, maybe they already have skills in their usage and this manager just places some more next to it.
But then there is the trouble figuring out which one is custom and which one is managed?
also where do I develop custom skills when I want to use them only with a single agent or later with multiple?
I could use the fallback dir, but it;s fiddeling with a lot of directories.
In this case it would be much easier, to ust create a skills dir within the project.
place all custom skills in there and via agentskills-manager link each skill to the agents where it should be used.
And then alongside pull other public skills to the agents as well.

meaning we should support both single skills from a dir as well as a skills dir with multiple skills:

```yaml
# some ideas for notation:
skills:
  - dir: skills/* # or something like this
  - name: *
    dir: ./skills
```

tbd: how should the semantics look like?
That they are easy to understand, expressive yet allow shorthands.

some edge cases to tinker about:
what if in one line I define a skill dir and in the next definition a single skill within the dir?
What should happen? warning, error, last one wins?? no clue.

---

should the config file has a version?
One the one hand yes, then we can do version changes, on the other hand I'd really like to keep it out for now.
Because it is extra hussle a user has to do on top.
Maybe for 

----

## shorthand syntax defining a skill

```yml
skills:

  # long form
  - name: code-reviewer
    protocol: https # ssh|https available
    source: github.com/anthropics/skills
    dir: skills/code-reviewer
    version: ^2.1.0 # or sha
  
  # shorthand (idea for now, does this work?)
  - "ssh://git:github.com/anthropics/skills#skills/code-reviewer@2.1.0"

  # private repo (idea for now, does this work?)
  - "git+ssh://git@git.company.com/skills#private-skill@v1"
```

In the future a shorthand syntax can be very handy.
But it's unclear what this syntax needs to hold.
And it's more work to implement and maintain.
Therefore, for now we will only stick with the longform syntax.
When we have a better understanding of the requirements and usage patterns, we will revisit the idea of a shorthand syntax.

---

per-skill agent targeting:

before this was in the readme:
> When `agents` is set on a skill, it must reference agents already declared in the global `agents` block — `asm` errors out otherwise to catch typos.

I think this is very wrong.
Because what if I have a single skill that only applies to a single agent. when listing the agent on the top it would get the default for all others as well. And I would've to define in all the other skills an array, too.

Terefore, the behaviour should be as follows:
The globals agents list is the default. when nothing specified in a skill, it uses the default list.
If a skill has a custom agents list definition, it uses this one only.
If this single skill want's to use a custom agent, then the agent definition lives within this agents array.

---

## Supported file names
inspiration from: https://taskfile.dev/docs/guide#supported-file-names

Task looks for files with the following names, in order of priority:

- agentskills.yml
- agentskills.yaml
- .agentskills.yml
- .agentskills.yaml
- .agents/skills.yml
- .agents/skills.yaml


For now, I do not use these names:
- skills.yml
- skills.yaml
- .skills.yml
- .skills.yaml

I like these names for ther shortness. But I think they are too generic and could be used by other tools as well. Therefore, I prefer to use the more specific names that include "agentskills" in them. Plus it aligns better with the standard and name of the tool.


---

## Lockfile handling

I believe this tool needs some kind of lockfile handling.

take inspiration from nix, cargo, taskfile, npm and the node package manager ecosystem with all its variations with yarn, pnpm, bun, deno, etc. and the python ecosystem with pip, uv.

this in the direction of how to handle the locakfile and how to install and cache skills locally. and how to link them.

### Locakfile naming

Potential options:
- agentskills.lock
- agentskills.lock.json
- .agentskills.lock
- .agentskills.lock.json
- .agents/skills.lock

Not sure how to proceed here right now. I have several ideas.
First, users can define within the agentskills config the name or even location of the lockfile (not sure if that makes sense, haven't seen this before in other package manager ecosystems).\
Another option would be to adapt the lockfile name to the config file name, e.g. `agentskills.lock` or `.agentskills.lock` or `skills.lock` or `.skills.lock`.\
The last resort option is to have a fixed name and location for the lockfile, which is the most common approach in other ecosystems.\
I think the lockfile should be named `agentskills.lock` and live in the same directory as the `agentskills.yml` config file. This keeps it simple and predictable for users, aligning with common practices in other package management systems.\
But again if users like to use a different location, having an aligned lockfile would be really nice. But I don't know if this is a good idea, because it adds complexity and makes it harder to find the lockfile. So maybe we should just stick with the default location and name for now.

Regarding the file type. The lockfile should be in JSON format. This is because JSON is widely supported, easy to read and write programmatically, and aligns with the practices of other package managers like npm and Cargo. It also allows for structured data that can be easily parsed and manipulated by tools.

Regarding the file type naming, the official standard way would be ending with `.json`, but some package managers like Cargo use `.lock` without an extension.
`.json` would be handy for other tools and editors becuse they directly know what's inside and how to handle it. `.lock` is more of a convention and doesn't provide any information about the file format.\
But, on the other hand, I like the short `.lock` ending better, because it is more concise, makes it clear that this file is a lockfile. Plus a lockfile mostly holds internals of the tool, nothing other tools or users need to look into or open in the editor. So I think `.lock` is the better choice for this tool.

---

## Language to develop this project

This tool acts as a package manager for all desktop operating systems.
From linux, macOS to Windows.
Therefore, we need a language that is cross-platform.

For me the languages in consideration are: Golang or Rust.

Why not something like Python or Node.js?
I levl these language as higher level languages that are not as performant and need more dependencies and complexity to ship them as a single binary.
Risk: These languages are well-known by a lot of people.
By choosing less popular languages people might be hesitant to contribute to the tool.

We still need to decide which language to use. Both have their pros and cons. Golang is known for its simplicity and ease of use, while Rust is known for its performance and safety features. We need to weigh these factors and decide which language best fits the needs of this project.

---

## Per Project skill modification

One idea is to allow per project skill modification. Meaning, a user can modify a skill for a specific project without affecting the global skill definition. This would allow for more flexibility and customization of skills on a per-project basis.

But, for now, I believe skills are mostly just installed and used. If you

That means we will plan or build a local skill modification feature for now.
When the usage of skills changes, we can revisit this.

Old comment:
modifying skills locally.
It's a nice idea, yet not any practice in reality.
therefore, we'll mark it as coming soon and rather ideas then actual stuff to use.
at best we place the content of it somewhere in the spec dir, maybe a proposals dir or something.
and then in the readme keep the heading and make a note, that we're still exploring how this could work with a link to the proposal. and the note feedback and thoughts are much appreciated.

---

## agentskills for global scope

Agents skills can aso be installed globally at the user home dir.

Eventually this package manager will make it possible to also provide config for global skills.
But for now we will focus on project specific skills.
