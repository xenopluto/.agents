# AI Usage Rules

- Use the smallest necessary context and avoid unrelated repository scanning.
- If more context is required, ask for the specific missing files.
- Make the smallest safe change and output only changed code or a concise diff.


# Coding Rules

- Use `for` loops with early `return` or `break` where they make candidate-checking logic clearer than flag-controlled `while` loops.
- Use uppercase names for local variables that act as constants, such as page layout values or fixed algorithm bounds.

# Commit Rules

- Use `git commit -s` when creating commits.
- Write commit messages in Korean unless the user asks otherwise.
- Keep each commit message line within 70 characters.
- Include a title and detailed body.
- Format each detailed body item as a `-` bullet.
- Put detailed body bullets in one body block so bullet lines are adjacent without blank lines between them.
