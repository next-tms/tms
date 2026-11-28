import { Controller } from "@hotwired/stimulus"

const BOUNDARY = '(?![\\p{L}\\p{N}])'
const SKIPPED_TAGS = [ 'NOSCRIPT', 'OPTION', 'SCRIPT', 'STYLE', 'TEMPLATE', 'TEXTAREA' ]
const SYMBOLS = '[®™]'

export default class extends Controller {
    static targets = [ 'notice' ]

    connect() {
        this.observer = new MutationObserver(() => this.schedule())
        this.observer.observe(document.body, { attributeFilter: [ 'class', 'hidden', 'placeholder', 'style' ], characterData: true, childList: true, subtree: true })
        this.update()
    }

    disconnect() {
        this.observer.disconnect()
        cancelAnimationFrame(this.frame)
    }

    schedule() {
        cancelAnimationFrame(this.frame)
        this.frame = requestAnimationFrame(() => this.update())
    }

    update() {
        const nodes = this.textNodes().filter(node => this.visible(node.parentElement))
        const placeholders = this.placeholders()

        this.noticeTargets.forEach(notice => {
            const { symbol, term } = notice.dataset
            const pattern = this.pattern(term)
            const mentioned = nodes.some(node => pattern.test(node.nodeValue)) || placeholders.some(placeholder => pattern.test(placeholder))

            notice.hidden = !mentioned
            this.mark(nodes, symbol, term)
        })
    }

    mark(nodes, symbol, term) {
        const marks = this.marks(term)
        const current = marks.find(element => this.visible(element) && this.pattern(term, '$').test(element.previousSibling?.nodeValue ?? ''))

        marks.filter(element => element !== current).forEach(element => element.remove())

        if (current || nodes.some(node => this.pattern(term, SYMBOLS).test(node.nodeValue))) return

        const pattern = this.pattern(term)
        const first = nodes.find(node => pattern.test(node.nodeValue))

        if (!first) return

        const element = document.createElement('span')

        element.dataset.trademarkMark = term
        element.textContent = symbol
        first.splitText(first.nodeValue.search(pattern) + term.length).before(element)
    }

    marks(term) {
        return Array.from(document.body.querySelectorAll('[data-trademark-mark]')).filter(element => element.dataset.trademarkMark === term)
    }

    pattern(term, suffix = BOUNDARY) {
        return new RegExp(`(?<![\\p{L}\\p{N}])${term.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}${suffix}`, 'u')
    }

    placeholders() {
        return Array.from(document.body.querySelectorAll('[placeholder]'))
            .filter(element => this.visible(element))
            .map(element => element.placeholder)
    }

    textNodes() {
        const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, { acceptNode: node => this.accept(node) })
        const nodes = []

        while (walker.nextNode()) nodes.push(walker.currentNode)

        return nodes
    }

    accept(node) {
        const parent = node.parentElement

        if (!parent || SKIPPED_TAGS.includes(parent.tagName) || parent.isContentEditable) return NodeFilter.FILTER_REJECT
        if (parent.closest('[data-trademark-mark]') || this.noticeTargets.some(notice => notice.contains(node))) return NodeFilter.FILTER_REJECT

        return NodeFilter.FILTER_ACCEPT
    }

    visible(element) {
        return element.checkVisibility({ visibilityProperty: true })
    }
}
