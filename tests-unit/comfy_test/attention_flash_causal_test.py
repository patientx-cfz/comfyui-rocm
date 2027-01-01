import torch
import torch.nn.functional as F

from comfy.cli_args import args

if not torch.cuda.is_available():
    args.cpu = True

from comfy.ldm.modules import attention
from comfy.ldm.qwen_image21 import model as qwen_image21


def _inputs():
    torch.manual_seed(0)
    q, k, v = (torch.randn(1, 3, 8) for _ in range(3))
    # right aligned causal: the two queries are the last two of the three keys
    mask = torch.tril(torch.ones(2, 3, dtype=torch.bool), diagonal=1)
    return q, k, v, mask


def _fake_flash(calls):
    def flash_attn(q, k, v, dropout_p, causal, softmax_scale):
        calls.append(causal)
        q, k, v = (t.transpose(1, 2) for t in (q, k, v))
        causal_mask = torch.tril(torch.ones(q.shape[-2], k.shape[-2], dtype=torch.bool), diagonal=k.shape[-2] - q.shape[-2])
        return F.scaled_dot_product_attention(q, k, v, attn_mask=causal_mask).transpose(1, 2)
    return flash_attn


def test_causal_mask_goes_to_flash(monkeypatch):
    q, k, v, mask = _inputs()
    calls = []
    monkeypatch.setattr(attention, "flash_attn_wrapper", _fake_flash(calls))
    actual = attention.attention_flash(q[:, :2], k, v, heads=2, mask=mask, causal=True)
    expected = attention.attention_pytorch(q[:, :2], k, v, heads=2, mask=mask)
    assert calls == [True]
    torch.testing.assert_close(actual, expected)


def test_qwen21_text_segment_goes_to_flash(monkeypatch):
    q, k, v, mask = _inputs()
    calls = []
    monkeypatch.setattr(attention, "flash_attn_wrapper", _fake_flash(calls))
    monkeypatch.setattr(qwen_image21, "optimized_attention", attention.attention_flash)
    heads_q, heads_k, heads_v = (attention.AttentionTensorContainer(t.reshape(1, 3, 2, 4)) for t in (q, k, v))
    actual = qwen_image21.block_causal_attention([(1, 3, mask)])(heads_q, heads_k, heads_v, heads=2)
    expected = attention.attention_pytorch(q[:, 1:3], k, v, heads=2, mask=mask)
    assert calls == [True]
    torch.testing.assert_close(actual, expected)


def test_other_masks_still_fall_back(monkeypatch):
    q, k, v, _ = _inputs()
    mask = torch.tensor([[True, False, True], [False, True, True], [True, True, False]])
    calls = []
    monkeypatch.setattr(attention, "flash_attn_wrapper", _fake_flash(calls))
    actual = attention.attention_flash(q, k, v, heads=2, mask=mask)
    expected = attention.attention_pytorch(q, k, v, heads=2, mask=mask)
    assert calls == []
    torch.testing.assert_close(actual, expected)
