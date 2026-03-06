import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import chatWithLoanData from '@salesforce/apex/LoanMomentumAIService.chatWithLoanData';

export default class LoanMomentumAIChat extends LightningElement {
    @api recordId; // Product Package Id
    @api isOpen = false;

    @track messages = [];
    @track userInput = '';
    @track isLoading = false;
    @track isTyping = false;
    @track isMinimized = false;
    @track conversationId = null;

    // Suggested questions for quick start
    suggestedQuestions = [
        'What are the key risks?',
        'Summarize portfolio health',
        'Any compliance concerns?'
    ];

    connectedCallback() {
        // Initialize with welcome message
        this.addSystemMessage(
            'Hi! I can answer questions about your loan portfolio. What would you like to know?'
        );
        // Generate unique conversation ID
        this.conversationId = this.generateConversationId();
    }

    generateConversationId() {
        return 'conv_' + Date.now() + '_' + Math.random().toString(36).substr(2, 9);
    }

    // Modal handlers
    @api
    openModal() {
        this.isOpen = true;
        this.isMinimized = false;
    }

    @api
    closeModal() {
        this.isOpen = false;
        this.isMinimized = false;
    }

    handleClose() {
        this.closeModal();
    }

    handleMinimize() {
        this.isMinimized = true;
    }

    handleExpand() {
        this.isMinimized = false;
    }

    // Handle user input - use oninput for real-time updates
    handleInputChange(event) {
        this.userInput = event.target.value;
    }

    handleKeyDown(event) {
        if (event.key === 'Enter' && !event.shiftKey) {
            event.preventDefault();
            this.handleSendMessage();
        }
    }

    handleSuggestedQuestion(event) {
        const question = event.currentTarget.dataset.question;
        this.userInput = question;
        this.handleSendMessage();
    }

    async handleSendMessage() {
        const message = this.userInput.trim();
        if (!message || this.isLoading) return;

        // Add user message
        this.addUserMessage(message);
        this.userInput = '';

        // Clear the input field manually
        const inputField = this.template.querySelector('.chat-input');
        if (inputField) {
            inputField.value = '';
        }

        this.isLoading = true;
        this.isTyping = true;

        try {
            // Build conversation history for context
            const conversationHistory = this.buildConversationHistory();

            // Call Apex
            const response = await chatWithLoanData({
                productPackageId: this.recordId,
                userMessage: message,
                conversationHistory: conversationHistory
            });

            this.isTyping = false;

            if (response.success) {
                if (response.content && response.content.trim()) {
                    this.addAssistantMessage(response.content);
                } else {
                    this.addErrorMessage('AI returned an empty response. Please try again.');
                }
            } else {
                this.addErrorMessage(response.errorMessage || 'Failed to get response.');
            }

        } catch (error) {
            this.isTyping = false;
            const msgs = this._reduceErrors(error);
            const errorMsg = msgs.join('; ') || 'An unknown error occurred';
            this.addErrorMessage(errorMsg);
            this.showToast('Error', errorMsg, 'error');
        } finally {
            this.isLoading = false;
        }
    }

    buildConversationHistory() {
        // Build array of message objects for context (last 10 messages)
        const recentMessages = this.messages.slice(-10);
        return JSON.stringify(recentMessages.map(msg => ({
            role: msg.isUser ? 'user' : (msg.isSystem ? 'system' : 'assistant'),
            content: msg.rawText || msg.text
        })));
    }

    addUserMessage(text) {
        this.messages = [...this.messages, {
            id: this.messages.length,
            text: text,
            rawText: text,
            isUser: true,
            isAssistant: false,
            isSystem: false,
            isError: false,
            timestamp: new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })
        }];
        this.scrollToBottom();
    }

    addAssistantMessage(text) {
        this.messages = [...this.messages, {
            id: this.messages.length,
            text: this.formatMarkdown(text),
            rawText: text,
            isUser: false,
            isAssistant: true,
            isSystem: false,
            isError: false,
            timestamp: new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })
        }];
        this.scrollToBottom();
    }

    addSystemMessage(text) {
        this.messages = [...this.messages, {
            id: this.messages.length,
            text: text,
            rawText: text,
            isUser: false,
            isAssistant: false,
            isSystem: true,
            isError: false,
            timestamp: new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })
        }];
    }

    addErrorMessage(text) {
        this.messages = [...this.messages, {
            id: this.messages.length,
            text: text,
            rawText: text,
            isUser: false,
            isAssistant: false,
            isSystem: false,
            isError: true,
            timestamp: new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })
        }];
        this.scrollToBottom();
    }

    formatMarkdown(text) {
        if (!text) return '';
        let formatted = text;
        // Convert **bold** to <strong>
        formatted = formatted.replace(/\*\*(.*?)\*\*/g, '<strong>$1</strong>');
        // Convert *italic* to <em>
        formatted = formatted.replace(/\*(.*?)\*/g, '<em>$1</em>');
        // Convert bullet points
        formatted = formatted.replace(/^- (.+)$/gm, '<li>$1</li>');
        formatted = formatted.replace(/(<li>.*<\/li>\n?)+/g, '<ul>$&</ul>');
        // Convert numbered lists
        formatted = formatted.replace(/^\d+\. (.+)$/gm, '<li>$1</li>');
        // Convert newlines to breaks
        formatted = formatted.replace(/\n/g, '<br/>');
        return formatted;
    }

    scrollToBottom() {
        setTimeout(() => {
            const container = this.template.querySelector('.chat-messages');
            if (container) {
                container.scrollTop = container.scrollHeight;
            }
        }, 50);
    }

    handleClearChat() {
        this.messages = [];
        this.conversationId = this.generateConversationId();
        this.addSystemMessage('Chat cleared. What would you like to know?');
    }

    // Getters
    get hasMessages() {
        return this.messages.length > 0;
    }

    get showSuggestions() {
        return this.messages.length <= 1 && !this.isLoading;
    }

    get sendButtonDisabled() {
        return !this.userInput || !this.userInput.trim() || this.isLoading;
    }

    get modalClass() {
        let cls = 'chat-modal';
        if (this.isOpen) cls += ' chat-modal--open';
        if (this.isMinimized) cls += ' chat-modal--minimized';
        return cls;
    }

    get backdropClass() {
        if (this.isMinimized) return 'chat-backdrop';
        return this.isOpen ? 'chat-backdrop chat-backdrop--open' : 'chat-backdrop';
    }

    get inputPlaceholder() {
        return this.isLoading ? 'Thinking...' : 'Ask a question...';
    }

    get unreadCount() {
        // Count messages since minimized (for badge)
        return this.messages.filter(m => m.isAssistant).length;
    }

    /**
     * Normalises the various Apex / LDS error shapes into a flat string array.
     */
    _reduceErrors(error) {
        if (!error) {
            return ['Unknown error'];
        }
        if (typeof error === 'string') {
            return [error];
        }
        if (Array.isArray(error)) {
            return error.reduce((acc, e) => acc.concat(this._reduceErrors(e)), []);
        }
        if (typeof error.message === 'string') {
            return [error.message];
        }
        if (error.body) {
            if (typeof error.body.message === 'string') {
                return [error.body.message];
            }
            if (Array.isArray(error.body)) {
                return error.body.reduce(
                    (acc, e) => acc.concat(this._reduceErrors(e)),
                    []
                );
            }
            if (typeof error.body === 'string') {
                return [error.body];
            }
        }
        if (typeof error.statusText === 'string') {
            return [error.statusText];
        }
        return [JSON.stringify(error)];
    }

    // Error handling
    getErrorMessage(error) {
        if (error.body) {
            if (error.body.message) return error.body.message;
            if (error.body.pageErrors?.length > 0) return error.body.pageErrors[0].message;
        }
        return error.message || 'An unknown error occurred';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant,
            mode: variant === 'error' ? 'sticky' : 'dismissable'
        }));
    }
}
