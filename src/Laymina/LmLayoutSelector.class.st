"
I hold the knowledge of when one kind of layout fits a graph: from the facts of an `LmGraphProfile`, I propose zero or more `LmLayoutProposal`s, each a configured layout with a score between 0 and 1 and its reasons. My subclasses are one per kind of layout; `LmLayoutAdvisor` asks all of them and ranks what they propose.

## Examples

```
LmLayoutAdvisor exampleCollectionHierarchy
```

## Design Rationale

- **Knowledge beside the layouts.** Layouts stay about placing nodes, with their parameters; what they are good at lives in their selector. A new layout brings its own selector, found by `LmLayoutAdvisor` as one of my subclasses, without changing the other selectors.
- **Scores instead of first-match rules.** The scores reproduce the rules of `LmAutomaticLayout`, in its order: a rule that came first scores higher (grid 1 for no edge, force 0.95 from 1000 nodes, circle 0.9, centered circle 0.85, tree or balloon tree 0.8, layered 0.7, stress or force 0.4). Below them, selectors also propose second choices (0.1 to 0.6), so that the advisor answers a ranked list, not one layout.
- **Zero, one or more proposals.** A selector proposes nothing for a graph its layout does not fit (a circle for a graph that is not a ring), and may propose its layout with different parameters.

## Usage

1. `LmLayoutAdvisor>>initialize` creates one instance of each of my subclasses; they keep no state, so one instance serves any number of graphs.
2. `LmLayoutAdvisor>>proposalsForProfile:` sends `proposalsFor:` with the profile of the level to lay out.
3. A subclass defines `name` (the kind, as `LmAutomaticLayout` names it), `newLayout` and `proposalsFor:`, usually answering `propose:because:`.

## Invariants and Assumptions

- Scores are between 0 and 1; every proposal has one reason at least.
"
Class {
	#name : 'LmLayoutSelector',
	#superclass : 'Object',
	#category : 'Laymina-Advisor',
	#package : 'Laymina',
	#tag : 'Advisor'
}

{ #category : 'instances' }
LmLayoutSelector class >> instanceDefault [
	"A selector of my kind, inherited by every selector."

	<sampleInstance>
	^ self new
]

{ #category : 'accessing' }
LmLayoutSelector >> name [
	"Answer the kind of layout I propose, as LmAutomaticLayout names it."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
LmLayoutSelector >> newLayout [
	"Answer a new layout of my kind, configured for my proposals."

	^ self subclassResponsibility
]

{ #category : 'proposing' }
LmLayoutSelector >> proposalsFor: aProfile [
	"Answer the proposals of my kind of layout for the graph aProfile describes: none when it does not fit, otherwise each with its score and reasons."

	^ self subclassResponsibility
]

{ #category : 'proposing' }
LmLayoutSelector >> propose: aScore because: aString [
	"Answer my proposals when the only one is a new layout of my kind, scored aScore for the reason aString."

	^ { (LmLayoutProposal
		   name: self name
		   layout: self newLayout
		   score: aScore
		   reasons: { aString }) }
]
