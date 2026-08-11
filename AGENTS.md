## Agent skills

### Issue tracker

Issues are tracked in GitHub Issues for this repository. See `docs/agents/issue-tracker.md`.

### Triage labels

Triage roles map to the repository's GitHub workflow-status labels. See `docs/agents/triage-labels.md`.

### Domain docs

This is a single-context repository: use root `CONTEXT.md` and `docs/adr/`. See `docs/agents/domain.md`.

<!-- managed-by: initialize-ios-project-guidelines -->
- Before creating a new product file, confirm its path and filename when the user has not specified them. Once the user confirms the path and filename, the agent may create the file. Never create or modify files under Pods, generated directories, or third-party code.
- Before creating a Git commit, use `$git-commit` to review the intended diff, stage only relevant files, and generate a Conventional Commit message.
- For work linked to a GitHub Issue, use `$github-issue-status` to establish a confirmed Issue branch before implementation and update the Issue when work starts or reaches a workflow milestone.

### Coding style

- Declare and configure UIKit controls with `private lazy var`. Keep control initialization, view hierarchy setup, and constraint setup in separate methods.
- Use SnapKit to define view layout constraints.
- Define reusable semantic UI colors in `LightChaser/Common/Colors.swift` and reference those tokens for shared backgrounds, confirmation buttons, and dialog text. Keep only one-off, local colors—such as a single gradient—at the point of use.
- Implement protocol conformances in dedicated `extension` blocks, declaring the conformance on the extension, for example `extension VideoViewController: UITableViewDataSource`.
- Place interaction handlers, including tap actions, gesture callbacks, and notification handlers, in dedicated `extension` blocks. Split extensions by event type or responsibility; do not accumulate them in the main view controller body.
- Use MVVM with RxSwift and RxCocoa for data binding between views and view models.
- Keep state management, data transformation, and business coordination in view models. View controllers should build views, bind view-model outputs, and forward user input only.
- Keep mutable event streams private in view models, for example `private let resultRelay = PublishRelay<Result>()`. Expose read-only `Observable` outputs instead, for example `var resultObservable: Observable<Result> { resultRelay.asObservable() }`.
- Capture `self` weakly in asynchronous callbacks and unwrap it safely to avoid retain cycles.

### Working style

- Prefer small, local changes over broad refactors.
- Before introducing a new abstraction, follow the implementation pattern in the nearest similar file.
- Keep edits scoped to the user request. Avoid opportunistic cleanup in unrelated files.
- For changes involving custom drawing, alpha, blur, masks, or gradients, validate the visual result with a rendered screen when a runnable simulator build is available.
- For simple color or spacing changes, keep the edit local and avoid introducing a new abstraction.

### Avoid

- Do not perform broad refactors for narrowly scoped tasks.
- Do not modify third-party or generated content unless the task explicitly requires it.
<!-- /managed-by: initialize-ios-project-guidelines -->
