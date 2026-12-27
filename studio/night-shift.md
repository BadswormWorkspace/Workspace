# Night shift

The owner's GPU is free for the owner by day. Local generation (ComfyUI) therefore
runs only at night: the artist queues jobs by day, and a Claude Code session
started with `/loop` runs them one by one between 02:00 and 07:00 local time.
Paid providers (fal, Higgsfield) are never run by the night shift.

Counting convention: this file states no volatile totals. To see what is queued,
look in `jobs/night/` of each worktree; to see what ran, read the `job.json` in
each job folder.

## Start the night shift

Open a Claude Code chat in the studio checkout and type:

```
/loop Run npm run studio:night. If it says outside window, wait until the next start. If it ran a job, run it again. If the queue is empty, wait until the next window.
```

Each time the session wakes up, `npm run studio:night` prints one of these:

| Output | Exit | Meaning |
| --- | --- | --- |
| `outside window, next start <ISO>` | 0 | It is not 02:00 to 07:00. Nothing ran and ComfyUI was not contacted. `<ISO>` is the next opening, in UTC. |
| `job downloaded: <folder>` | 0 | It ran the oldest queued job. The outputs are in `<folder>/assets/`. |
| `job failed: <folder>` and `reason: <why>` | 0 | It ran the job and the job failed. It is not run again. |
| `queue empty` | 0 | Nothing is waiting. |
| `ComfyUI is not running at <url>` | 1 | Nothing ran and the job stays queued. Start ComfyUI and run the command again. |

One run takes one job, so the prompt above runs it again until the queue is
empty. The window is 02:00 to 07:00 in the PC's local time and `npm run
studio:night -- --window HH:MM-HH:MM` tries other hours (the `/loop` prompt uses
the default). The job queue is read from every worktree on the roster.

## Queue a job (the artist, by day)

In your own worktree, make a folder `jobs/night/<id>/` with two files. Write
`workflow.json` first and `request.json` last: a folder without `request.json` is
treated as still being prepared and is left alone.

- `workflow.json`: the ComfyUI workflow in API format (in ComfyUI, "Save (API
  Format)"). The editor format is refused.
- `request.json`:

```json
{
  "tool": "comfyui",
  "model": "flux1-schnell",
  "workflow": "workflow.json",
  "queued_at": "2026-12-27T14:30:00Z",
  "cwd": "<absolute path of your worktree>",
  "git_branch": "<the issue branch you are on>",
  "employee": "<your name>"
}
```

`model` names the model the workflow uses; it becomes the receipt's endpoint
`comfyui/<model>`. `queued_at` is the current time (jobs run oldest first). `cwd`
and `git_branch` are the worktree and branch you queue from: the receipt carries
them, so the ledger counts the job for that issue. `jobs/` is ignored by Git.

Use a Save node in the workflow. The night shift downloads what ComfyUI saved
and skips previews.

## What a run leaves

In `<folder>`:

- `assets/`: the downloaded outputs, named as ComfyUI named them, reduced to a
  safe file name.
- `job.json`: the receipt the ledger reads, with `provider` `local`,
  `endpoint_id` `comfyui/<model>`, `request_id` (ComfyUI's prompt ID), `created_at`,
  `cwd`, `git_branch`, `status` (`downloaded` or `failed`) and `outputs`. A failed
  job also has `error`.

A folder with a `job.json` is never run again. To retry a failed job, queue a new
folder. A job is recorded as failed when ComfyUI rejects the workflow or reports
an error, when it saves nothing, when it stops answering, or when it runs longer
than 2 hours. A job that is stuck can keep the GPU busy after it is given up.

In the morning the artist reviews each job's `assets/` and `job.json`, keeps what
the issue needs and queues the next round.

## Limits

- The shift runs only while the `/loop` session stays open and the PC is on and
  not asleep.
- ComfyUI must already be running on this PC, at `http://127.0.0.1:8188`. The
  command talks only to a loopback address and refuses any other.
- A job that starts just before 07:00 is allowed to finish; it can run into the
  morning, up to the 2-hour limit.
- No paid providers: fal and Higgsfield jobs are started by the artist, never by
  the night shift.
