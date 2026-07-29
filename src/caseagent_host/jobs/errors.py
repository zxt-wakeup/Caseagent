class ExecutionFailed(RuntimeError):
    """The configured executor could not produce a valid result."""


class ExecutionTimeout(ExecutionFailed):
    pass


class ExecutionCancelled(ExecutionFailed):
    pass

