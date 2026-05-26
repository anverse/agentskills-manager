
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

---

allow broader compatibility.
meaning, by deault search for configs, when the first one is found, it'll use it:
- `agentskills.yml`
- `agentskills.yaml`
- `.agentskills.yml`
- `.agentskills.yaml`
- `skills.yml`
- `skills.yaml`
- `.skills.yml`
- `.skills.yaml`
- `.agents/skills.yml`
- `.agents/skills.yaml`

I'd recommend running either with `agentskills.[yml|yaml]` or `.agentskills.[yml|yaml]` and put the `.agents` dir into gitignore file.

----

shorthand syntax defining a skill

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

modifying skills locally.
It's a nice idea, yet not any practice in reality.
therefore, we'll mark it as coming soon and rather ideas then actual stuff to use.
at best we place the content of it somewhere in the spec dir, maybe a proposals dir or something.
and then in the readme keep the heading and make a note, that we're still exploring how this could work with a link to the proposal. and the note feedback and thoughts are much appreciated.

