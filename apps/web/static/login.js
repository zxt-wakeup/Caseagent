const form = document.querySelector("#loginForm");
const errorLabel = document.querySelector("#loginError");
const submitButton = document.querySelector("#loginSubmit");

form.addEventListener("submit", async (event) => {
  event.preventDefault();
  errorLabel.hidden = true;
  submitButton.disabled = true;
  submitButton.textContent = "正在验证...";
  try {
    const response = await fetch("/api/auth/login", {
      method: "POST",
      cache: "no-store",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        username: document.querySelector("#loginUsername").value,
        password: document.querySelector("#loginPassword").value
      })
    });
    const payload = await response.json().catch(() => ({}));
    if (!response.ok) throw new Error(payload.error || "登录失败");
    window.location.replace("/");
  } catch (error) {
    errorLabel.textContent = error.message;
    errorLabel.hidden = false;
    document.querySelector("#loginPassword").select();
  } finally {
    submitButton.disabled = false;
    submitButton.textContent = "进入归因工作台";
  }
});
