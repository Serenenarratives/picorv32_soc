#ifndef GREET_COUNT
#define GREET_COUNT 10
#endif

#define UART_TX     (*(volatile unsigned char *)0x10000000)
#define UART_RX     (*(volatile unsigned char *)0x10000004)
#define UART_STATUS (*(volatile unsigned int  *)0x10000008)

static void uart_putc(char c) {
    UART_TX = (unsigned char)c; /* Hardware AXI backpressure stalls when TX is busy */
}

static void uart_puts(const char *s) {
    while (*s) {
        uart_putc(*s++);
    }
}

static char uart_getc(void) {
    while (!(UART_STATUS & 0x2u)) {
        /* Poll STATUS bit[1] = rx_buf_valid */
    }
    return (char)UART_RX; /* Reading RX clears rx_buf_valid */
}

int main(void) {
    for (int i = 0; i < GREET_COUNT; i++) {
        uart_puts("Hello Deepak from Nielit!\n");
    }
    while (1) {
        uart_putc(uart_getc());
    }
}
