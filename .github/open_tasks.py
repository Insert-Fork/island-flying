"""Creates the milestones and issues in tasks.json. Safe to run again: it skips what exists.

A task with "was" replaces the title and text of the issue that has that title.
"""
import json
import os
import pathlib
import subprocess
import time

REPO = os.environ["GITHUB_REPOSITORY"]


def api(path, method="GET", **fields):
    command = ["gh", "api", "--method", method, f"repos/{REPO}/{path}"]
    if method == "GET":
        command += ["--paginate", "--slurp"]
        pages = json.loads(subprocess.run(command, check=True, capture_output=True, text=True).stdout)
        return [item for page in pages for item in page]
    command += ["--input", "-"]
    result = subprocess.run(command, check=True, capture_output=True, text=True, input=json.dumps(fields))
    return json.loads(result.stdout)


def main():
    plan = json.loads((pathlib.Path(__file__).parent / "tasks.json").read_text())
    if plan["repo"] != REPO.split("/")[1]:
        print(f"These tasks are for {plan['repo']}, not for {REPO}. Nothing to do.")
        return

    milestones = {m["title"]: m["number"] for m in api("milestones?state=all&per_page=100")}
    issues = {i["title"]: i["number"] for i in api("issues?state=all&per_page=100")}
    for milestone in plan["milestones"]:
        title = milestone["title"]
        if title not in milestones:
            made = api("milestones", "POST", title=title, description=milestone["description"])
            milestones[title] = made["number"]
            print(f"Milestone: {title}")
        for task in milestone["tasks"]:
            body = f"{task['what']}\n\n**Done when**\n{task['done']}\n\n{milestone['note']}"
            if task.get("was") in issues:
                api(f"issues/{issues[task['was']]}", "PATCH", title=task["title"], body=body)
                print(f"Updated: {task['title']}")
                continue
            if task["title"] in issues:
                continue
            api("issues", "POST", title=task["title"], body=body,
                milestone=milestones[title], labels=task.get("labels", []))
            print(f"Task: {task['title']}")
            time.sleep(1)


if __name__ == "__main__":
    main()
