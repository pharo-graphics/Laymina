"
I rank bids by the weighted mean of the values my `LmBidCriterion`s give them, between 0 and 1 (`valueOf:`, `rank:`). The weights say what matters to the user: `byFit` reproduces the choices of `LmAutomaticLayout`, `byFitAndSpeed` lets a cheap layout that fits less come first.

## Examples

```
LmBidRanking instanceFitAndSpeed
```

## Design Rationale

- **A weighted mean**, so that adding a criterion does not change the scale: a value stays between 0 and 1 whatever the weights.
- **Criteria are objects**, so that new ones (interaction, measured crossings, distance to a goal extent) are added without changing me.
- **Equal values keep their order** (`rank:` uses a stable sort), so that a ranking is the same every time.

## Usage

1. Code that chooses a layout creates me with `byFit`, `byFitAndSpeed`, or `new` and `weigh:by:`, and gives me to an `LmLayoutAdvisor` (`ranking:`).
2. `LmLayoutBasket` asks me `rank:` and `valueOf:`.
3. I am set up once then only read; one instance serves any number of baskets.

## Invariants and Assumptions

- Weights are positive; with no criterion, every bid is worth 0.
"
Class {
	#name : 'LmBidRanking',
	#superclass : 'Object',
	#instVars : [
		'weights'
	],
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'instance creation' }
LmBidRanking class >> byFit [
	"Answer a ranking by fit only: the choices of LmAutomaticLayout."

	^ self new
		  weigh: LmFitCriterion new by: 1;
		  yourself
]

{ #category : 'instance creation' }
LmBidRanking class >> byFitAndSpeed [
	"Answer a ranking weighing fit and speed equally: a cheap layout that fits less may come first."

	^ self new
		  weigh: LmFitCriterion new by: 1;
		  weigh: LmSpeedCriterion new by: 1;
		  yourself
]

{ #category : 'instances' }
LmBidRanking class >> instanceFitAndSpeed [
	"A ranking weighing fit and speed equally."

	<sampleInstance>
	^ self byFitAndSpeed
]

{ #category : 'initialization' }
LmBidRanking >> initialize [

	super initialize.
	weights := OrderedCollection new
]

{ #category : 'ranking' }
LmBidRanking >> rank: aCollection [
	"Answer the bids of aCollection, best value first; bids of equal value keep their order."

	| values |
	values := IdentityDictionary new.
	aCollection do: [ :each | values at: each put: (self valueOf: each) ].
	^ aCollection asArray sorted: [ :a :b | (values at: a) >= (values at: b) ]
]

{ #category : 'ranking' }
LmBidRanking >> valueOf: aBid [
	"Answer the mean of the values my criteria give aBid, weighted by their weights, between 0 and 1; 0 when I have no criterion."

	| total |
	total := weights inject: 0 into: [ :sum :each | sum + each value ].
	total = 0 ifTrue: [ ^ 0 ].
	^ (weights inject: 0 into: [ :sum :each | sum + (each value * (each key valueOf: aBid)) ]) / total
]

{ #category : 'accessing' }
LmBidRanking >> weigh: aCriterion by: aNumber [
	"Count aCriterion with the weight aNumber in my value of a bid."

	weights add: aCriterion -> aNumber
]
