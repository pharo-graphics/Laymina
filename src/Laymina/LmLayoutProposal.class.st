"
I am a layout proposed for a graph by an `LmLayoutSelector`: a configured layout, ready to place the level, with the kind it is (`name`, as `LmAutomaticLayout` names kinds), a score between 0 and 1 telling how well it should fit, and the reasons for that score, in words.

## Examples

```
LmLayoutProposal instanceGrid
```

## Design Rationale

- **A configured instance, not a class.** A selector may propose the same layout twice with other parameters (another orientation, a width limit), and each proposal must be placeable as it is.
- **Reasons in words.** Tools show them next to the score, so that a user sees why a layout was proposed, and a developer why a score is what it is.
- **Scores compare across selectors.** They are only meaningful relative to each other: `LmLayoutAdvisor` ranks proposals by score.

## Usage

1. `LmLayoutSelector>>propose:because:` creates me with `name:layout:score:reasons:`.
2. `LmLayoutAdvisor>>proposalsFor:` collects and ranks me; whoever asks it reads my `score` and `reasons`, then places a level with my `layout`.
3. I do not change once created; my layout is a fresh one, owned by whoever uses it.
"
Class {
	#name : 'LmLayoutProposal',
	#superclass : 'Object',
	#instVars : [
		'layout',
		'score',
		'reasons',
		'name'
	],
	#category : 'Laymina-Advisor',
	#package : 'Laymina',
	#tag : 'Advisor'
}

{ #category : 'instances' }
LmLayoutProposal class >> instanceGrid [
	"A proposal of a grid, for a graph without edges."

	<sampleInstance>
	^ self
		  name: #grid
		  layout: LmGridLayout new
		  score: 1
		  reasons: #( 'no edge: nodes only need places' )
]

{ #category : 'instance creation' }
LmLayoutProposal class >> name: aSymbol layout: aLayout score: aNumber reasons: aCollection [
	"Answer a proposal of aLayout, of the kind aSymbol, scored aNumber between 0 and 1 for the reasons of aCollection of strings."

	^ self new
		  setName: aSymbol
		  layout: aLayout
		  score: aNumber
		  reasons: aCollection
]

{ #category : 'accessing' }
LmLayoutProposal >> layout [

	^ layout
]

{ #category : 'accessing' }
LmLayoutProposal >> name [
	"Answer the kind of layout I propose, as LmAutomaticLayout names it (#grid, #layered, ...)."

	^ name
]

{ #category : 'printing' }
LmLayoutProposal >> printOn: aStream [

	aStream << name << ' (' << (score printShowingDecimalPlaces: 2) << ')'
]

{ #category : 'accessing' }
LmLayoutProposal >> reasons [

	^ reasons
]

{ #category : 'accessing' }
LmLayoutProposal >> score [

	^ score
]

{ #category : 'initialization' }
LmLayoutProposal >> setName: aSymbol layout: aLayout score: aNumber reasons: aCollection [

	name := aSymbol.
	layout := aLayout.
	score := aNumber.
	reasons := aCollection
]
