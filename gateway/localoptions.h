#ifndef DROPBEAR_LOCALOPTIONS_H_
#define DROPBEAR_LOCALOPTIONS_H_

/* Wyłączamy funkcje, których brama nie potrzebuje. */
#define DROPBEAR_X11FWD 0
#define DROPBEAR_SVR_AGENTFWD 0
#define DROPBEAR_SVR_PASSWORD_AUTH 0

/* Brama obsługuje wyłącznie TCP reverse forwarding. */
#define DROPBEAR_SVR_LOCALTCPFWD 0
#define DROPBEAR_SVR_LOCALSTREAMFWD 0
#define DROPBEAR_SVR_REMOTESTREAMFWD 0

/* Pozostawiamy zdalne przekierowanie TCP. */
#define DROPBEAR_SVR_REMOTETCPFWD 1

/* Uwierzytelnianie wyłącznie kluczem publicznym. */
#define DROPBEAR_SVR_PUBKEY_AUTH 1
#define DROPBEAR_SVR_PUBKEY_OPTIONS 1

#endif
