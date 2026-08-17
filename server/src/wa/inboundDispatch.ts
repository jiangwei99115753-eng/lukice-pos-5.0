import { handleWaInboundApprove, type WaInboundApproveInput, type WaInboundApproveResult } from './inboundApprove';
import { handleWaInboundCreateMerchant } from './inboundMerchant';
import { scanWaCreateMerchant } from './inboundMerchantParse';

export type WaInboundBody = WaInboundApproveInput;

export type WaInboundResult = WaInboundApproveResult & {
  created?: boolean;
};

/** QR 批准优先；否则尝试 `开户&店名&电话&类型`. */
export async function handleWaInbound(body: WaInboundBody): Promise<WaInboundResult> {
  if (scanWaCreateMerchant(body)) {
    return handleWaInboundCreateMerchant(body);
  }
  return handleWaInboundApprove(body);
}
