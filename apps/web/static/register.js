const form = document.querySelector("#registerForm");
const message = document.querySelector("#registerMessage");
const button = document.querySelector("#registerSubmit");

form.addEventListener("submit", async (event) => {
  event.preventDefault();
  const password = document.querySelector("#password").value;
  if (password !== document.querySelector("#passwordConfirm").value) {
    message.textContent = "两次输入的密码不一致";
    message.hidden = false;
    return;
  }
  button.disabled = true;
  button.textContent = "正在提交...";
  try {
    const response = await fetch("/api/auth/register", {
      method: "POST",
      cache: "no-store",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        display_name: document.querySelector("#displayName").value,
        password
      })
    });
    const payload = await response.json().catch(() => ({}));
    if (!response.ok) throw new Error(payload.error || "注册申请提交失败");
    form.reset();
    message.textContent = "申请已提交，请等待管理员审批。";
    message.classList.add("success");
    message.hidden = false;
    button.hidden = true;
  } catch (error) {
    message.textContent = error.message;
    message.hidden = false;
  } finally {
    button.disabled = false;
    button.textContent = "提交审批";
  }
});
