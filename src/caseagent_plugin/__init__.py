"""CaseAgent-specific behavior layered onto Hermes Feishu adapter."""

from .adapter_patch import install


def register(ctx: object) -> None:
    del ctx
    install()


__all__ = ["install", "register"]
